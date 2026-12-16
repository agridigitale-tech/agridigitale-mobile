const https = require('https');
const Utilisateur = require('../models/Utilisateur');

const ONESIGNAL_APP_ID = process.env.ONESIGNAL_APP_ID;
const ONESIGNAL_API_KEY = process.env.ONESIGNAL_API_KEY;

// OneSignal n'accepte que des "subscription_id" au format UUID (v4).
// Un seul token au format différent (ancien token FCM brut, token tronqué)
// fait échouer TOUTE la requête en HTTP 400 → aucune notification ne part.
// On filtre donc les tokens avant l'envoi et on purge les invalides.
const UUID_SOUSCRIPTION =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const estUuidValide = (token) =>
  typeof token === 'string' && UUID_SOUSCRIPTION.test(token.trim());

// Conserve uniquement les tokens exploitables et supprime de la base
// les tokens corrompus / hérités de l'ancienne API FCM.
const filtrerTokensValides = async (utilisateurs) => {
  const valides = [];
  const invalides = [];

  for (const u of utilisateurs) {
    const token = (u.tokenFCM || '').trim();
    if (!token) continue;
    if (estUuidValide(token)) valides.push(token);
    else invalides.push({ _id: u._id, token });
  }

  if (invalides.length > 0) {
    try {
      await Utilisateur.updateMany(
        { _id: { $in: invalides.map((i) => i._id) } },
        { $unset: { tokenFCM: '' } }
      );
      console.log(
        `[OneSignal] ${invalides.length} token(s) invalide(s) purgé(s) de la base`
      );
    } catch (err) {
      console.error('[OneSignal] Purge des tokens invalides impossible :', err.message);
    }
  }

  return valides;
};

// Retire de la base les subscription_id que OneSignal signale comme
// invalides (app désinstallée, token expiré, réinscription).
const purgerTokensRejetes = async (tokensRejetes = []) => {
  if (!Array.isArray(tokensRejetes) || tokensRejetes.length === 0) return;
  try {
    const res = await Utilisateur.updateMany(
      { tokenFCM: { $in: tokensRejetes } },
      { $unset: { tokenFCM: '' } }
    );
    console.log(
      `[OneSignal] ${res.modifiedCount} subscription_id rejete(s) purge(s) de la base`
    );
  } catch (err) {
    console.error('[OneSignal] Purge des tokens rejetés impossible :', err.message);
  }
};

const _envoyerOneSignal = (body) => new Promise((resolve, reject) => {
  const data = JSON.stringify(body);
  const req = https.request({
    hostname: 'api.onesignal.com',
    path: '/notifications',
    method: 'POST',
    headers: {
      'Authorization': `Key ${ONESIGNAL_API_KEY}`,
      'Content-Type': 'application/json',
      'Content-Length': Buffer.byteLength(data),
    },
  }, (res) => {
    let result = '';
    res.on('data', chunk => result += chunk);
    res.on('end', () => {
      let body = {};
      try { body = JSON.parse(result); } catch (_) { body = { raw: result }; }
      resolve({ status: res.statusCode, body });
    });
  });
  req.on('error', reject);
  req.write(data);
  req.end();
});

// Canal créé par l'app (notification_service.dart). Sans lui, Android range les envois dans « Misc ».
const CANAL_ANDROID = 'agridigitale_channel';

const notifierNouvelArticle = async (article) => {
  try {
    // Diffuser à TOUS les abonnés OneSignal (segment All).
    // Cela garantit que chaque utilisateur (qu'il soit connecté avec un compte
    // ou simple visiteur anonyme) reçoive la notification du nouvel article.
    const body = {
      app_id: ONESIGNAL_APP_ID,
      included_segments: ['All'],
      headings: { en: 'AgriDigitale — Nouvel article', fr: 'AgriDigitale — Nouvel article' },
      contents: { en: article.titre, fr: article.titre },
      existing_android_channel_id: CANAL_ANDROID,
      data: { type: 'nouvel_article', articleId: article._id ? article._id.toString() : '', categorie: article.categorie || '' },
      priority: 10,
      android_visibility: 1,
      content_available: true,
      ios_badgeType: 'Increase',
      ios_badgeCount: 1,
      ttl: 259200,
      collapse_id: `article_${article._id ? article._id.toString() : Date.now()}`,
    };

    const result = await _envoyerOneSignal(body);
    console.log(`[OneSignal] Nouvel article diffusé au segment All — status: ${result.status}`);

    if (result.status >= 400) {
      console.error(
        `[OneSignal] Envoi en erreur (${result.status}) :`,
        JSON.stringify(result.body).substring(0, 300)
      );
    }
  } catch (err) {
    console.error('[OneSignal] Erreur notifierNouvelArticle :', err.message);
  }
};

const envoyerNotificationManuelle = async (titre, message, playerIds = [], data = null) => {
  // Même filtrage que pour les notifications d'articles : un token au mauvais
  // format ferait échouer l'envoi complet.
  const tokens = (playerIds || []).filter(estUuidValide);
  const rejets = (playerIds || []).filter((t) => t && !estUuidValide(t));

  if (rejets.length > 0) {
    console.log(`[OneSignal] ${rejets.length} token(s) manuel(s) au format invalide ignoré(s)`);
  }

  const body = {
    app_id: ONESIGNAL_APP_ID,
    headings: { en: titre, fr: titre },
    contents: { en: message, fr: message },
    existing_android_channel_id: CANAL_ANDROID,
  };
  // Données lues par l'app au clic (ex. { type: 'nouvelle_revue' })
  if (data) body.data = data;

  if (tokens.length > 0) {
    body.include_subscription_ids = tokens;
  } else {
    body.included_segments = ['All'];
  }

  const result = await _envoyerOneSignal(body);

  const rejetes = result.body?.errors?.invalid_player_ids;
  if (Array.isArray(rejetes) && rejetes.length > 0) {
    await purgerTokensRejetes(rejetes);
  }

  return result;
};

// Enregistre la notification pour tous les utilisateurs puis l'envoie à ceux qui ont un token
const diffuserATous = async (titre, message, data = null) => {
  const Utilisateur = require('../models/Utilisateur');
  const Notification = require('../models/Notification');
  const tous = await Utilisateur.find({}).select('tokenFCM _id');
  if (tous.length > 0) {
    await Notification.insertMany(tous.map((u) => ({ titre, message, destinataire: u._id, lu: false })));
  }
  const tokens = tous.map((u) => u.tokenFCM).filter(Boolean);
  if (tokens.length > 0) await envoyerNotificationManuelle(titre, message, tokens, data);
  return { sauvegardes: tous.length, envoyes: tokens.length };
};

module.exports = { notifierNouvelArticle, envoyerNotificationManuelle, diffuserATous };
