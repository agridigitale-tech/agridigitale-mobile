// Page de partage d'article : WhatsApp/Facebook lisent les balises og: de cette page
// (image recompressée, légère et rapide) puis le visiteur est redirigé vers l'article du site.

const express = require('express');
const axios = require('axios');
const mongoose = require('mongoose');
const sharp = require('sharp');
const Article = require('../models/Article');
const { urlAbsolue } = require('../services/rss.service');

const router = express.Router();

const POIDS_MAX = 300 * 1024; // WhatsApp ignore les images d'aperçu trop lourdes (~600 Ko)
const CACHE_MAX = 60; // ~60 × 150 Ko ≈ 9 Mo de RAM

// Cache mémoire des miniatures déjà compressées (id article → Buffer JPEG)
const cacheImages = new Map();
// Compressions en cours, pour ne pas compresser deux fois la même image en parallèle
const enCours = new Map();

const echapper = (s) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const origine = (req) => process.env.BACKEND_PUBLIC_URL || `https://${req.get('host')}`;

const lienArticle = (a) => a.lienSource || 'https://www.agridigitale.net';

const trouverArticle = (id) =>
  mongoose.isValidObjectId(id)
    ? Article.findById(id).select('titre resume image lienSource').lean()
    : null;

const compresser = async (urlImage) => {
  const rep = await axios.get(urlImage, {
    responseType: 'arraybuffer',
    timeout: 8000,
    maxContentLength: 15 * 1024 * 1024,
    headers: { 'User-Agent': 'Mozilla/5.0' },
  });
  const base = sharp(rep.data, { failOn: 'none' })
    .rotate()
    .resize(1200, 1200, { fit: 'inside', withoutEnlargement: true })
    .flatten({ background: '#ffffff' }); // PNG transparent → fond blanc en JPEG
  for (const qualite of [80, 65, 50]) {
    const sortie = await base.clone().jpeg({ quality: qualite, mozjpeg: true }).toBuffer();
    if (sortie.length <= POIDS_MAX || qualite === 50) return sortie;
  }
};

const obtenirMiniature = async (id, urlImage) => {
  if (cacheImages.has(id)) return cacheImages.get(id);
  if (!enCours.has(id)) {
    enCours.set(
      id,
      compresser(urlImage)
        .then((buf) => {
          if (cacheImages.size >= CACHE_MAX) cacheImages.delete(cacheImages.keys().next().value);
          cacheImages.set(id, buf);
          return buf;
        })
        .finally(() => enCours.delete(id))
    );
  }
  return enCours.get(id);
};

// GET /partage/:id → page avec balises og:, redirige les humains vers l'article
router.get('/:id', async (req, res, next) => {
  try {
    const a = await trouverArticle(req.params.id);
    if (!a) return res.redirect(302, 'https://www.agridigitale.net');

    const lien = lienArticle(a);
    const titre = `${a.titre} - Agridigitale`;
    const description = String(a.resume || '').replace(/<[^>]*>/g, '').trim().slice(0, 200);
    const urlImage = a.image ? `${origine(req)}/partage/${a._id}/image.jpg` : '';

    // Lance la compression tout de suite : l'image sera prête quand WhatsApp la demandera
    if (a.image) obtenirMiniature(String(a._id), urlAbsolue(a.image)).catch(() => {});

    res.set('Cache-Control', 'public, max-age=3600');
    res.type('html').send(`<!DOCTYPE html>
<html lang="fr"><head>
<meta charset="utf-8">
<title>${echapper(titre)}</title>
<meta name="description" content="${echapper(description)}">
<meta property="og:type" content="article">
<meta property="og:site_name" content="Agridigitale">
<meta property="og:title" content="${echapper(titre)}">
<meta property="og:description" content="${echapper(description)}">
<meta property="og:url" content="${echapper(lien)}">
${urlImage ? `<meta property="og:image" content="${echapper(urlImage)}">
<meta property="og:image:type" content="image/jpeg">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:image" content="${echapper(urlImage)}">` : ''}
<link rel="canonical" href="${echapper(lien)}">
<meta http-equiv="refresh" content="0;url=${echapper(lien)}">
</head><body>
<script>location.replace(${JSON.stringify(lien).replace(/</g, '\\u003c')});</script>
<a href="${echapper(lien)}">${echapper(a.titre)}</a>
</body></html>`);
  } catch (err) {
    next(err);
  }
});

// GET /partage/:id/image.jpg → miniature JPEG ≤ 300 Ko, en cache mémoire
router.get('/:id/image.jpg', async (req, res) => {
  try {
    let buf = cacheImages.get(req.params.id); // déjà compressée : pas d'aller-retour MongoDB
    if (!buf) {
      const a = await trouverArticle(req.params.id);
      if (!a || !a.image) return res.status(404).end();
      buf = await obtenirMiniature(String(a._id), urlAbsolue(a.image));
    }
    res.set('Content-Type', 'image/jpeg');
    res.set('Cache-Control', 'public, max-age=604800, immutable');
    res.send(buf);
  } catch (err) {
    res.status(502).end();
  }
});

module.exports = router;
