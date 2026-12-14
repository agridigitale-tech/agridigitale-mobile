const { diffuserATous } = require('../services/notification.service');
const Utilisateur = require('../models/Utilisateur');
const Notification = require('../models/Notification');

// Enregistrer le Player ID OneSignal dans tokenFCM
exports.enregistrerToken = async (req, res, next) => {
  try {
    const { token } = req.body;
    if (!token) return res.status(400).json({ message: 'Token manquant' });

    // OneSignal n'accepte que des subscription_id au format UUID.
    // Un token au autre format (ancien FCM brut) ferait échouer tous les envois.
    const subscriptionId = String(token).trim();
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(subscriptionId)) {
      return res.status(400).json({ message: 'Format de token invalide' });
    }

    await Utilisateur.findByIdAndUpdate(req.utilisateurId, { tokenFCM: subscriptionId });
    res.json({ success: true });
  } catch (err) { next(err); }
};

exports.envoyerManuelle = async (req, res, next) => {
  try {
    const { titre, message } = req.body;

    if (!titre || !message) {
      return res.status(400).json({ message: 'Le titre et le message sont obligatoires' });
    }

    const { sauvegardes, envoyes } = await diffuserATous(titre, message);
    if (envoyes === 0) {
      return res.json({ success: true, message: `Notification sauvegardée pour ${sauvegardes} utilisateur(s), aucun token FCM`, envoyes: 0 });
    }

    res.json({
      success: true,
      message: `Notification envoyée à ${envoyes} utilisateur(s)`,
      envoyes,
    });
  } catch (err) {
    next(err);
  }
};

// Compter les notifications non lues de l'utilisateur connecté
exports.getNonLues = async (req, res, next) => {
  try {
    const count = await Notification.countDocuments({
      destinataire: req.utilisateurId,
      lu: false,
    });
    res.json({ count });
  } catch (err) {
    next(err);
  }
};

// Lister toutes les notifications de l'utilisateur (lues + non lues)
exports.listerNotifications = async (req, res, next) => {
  try {
    const notifs = await Notification.find({ destinataire: req.utilisateurId })
      .sort({ createdAt: -1 })
      .limit(50)
      .lean();
    // Ajouter articleId (string) pour le Flutter
    const result = notifs.map(n => ({
      ...n,
      articleId: n.article ? n.article.toString() : null,
    }));
    res.json(result);
  } catch (err) {
    next(err);
  }
};

// Marquer toutes les notifications de l'utilisateur comme lues
exports.marquerLues = async (req, res, next) => {
  try {
    await Notification.updateMany(
      { destinataire: req.utilisateurId, lu: false },
      { $set: { lu: true } }
    );
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
};
