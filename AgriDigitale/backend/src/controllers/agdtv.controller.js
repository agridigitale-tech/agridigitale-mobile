//permet de lister les vidéos de la chaîne YouTube AgriDigitale

const VideoAGDTV = require('../models/VideoAGDTV');
const { decoderEntitesHtml } = require('../services/agdtv.service');

exports.listerVideos = async (req, res, next) => {
  try {
    const videos = await VideoAGDTV.find().sort({ datePublication: -1 }).lean();
    // Décodage aussi à la lecture : corrige les titres déjà stockés avant le correctif
    res.json(videos.map(v => ({ ...v, titre: decoderEntitesHtml(v.titre) })));
  } catch (err) { next(err); }
};