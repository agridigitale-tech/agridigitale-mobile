const mongoose = require('mongoose');
const { Readable } = require('stream');
const Revue = require('../models/Revue');

const bucket = () => new mongoose.mongo.GridFSBucket(mongoose.connection.db, { bucketName: 'revues' });

// N'accepte que des URL https publiques (pas de javascript:, file:, réseau local…)
const urlValide = (u) => {
  try {
    const p = new URL(String(u).trim());
    return p.protocol === 'https:' && !/^(localhost|127\.|10\.|192\.168\.|169\.254\.)/.test(p.hostname);
  } catch (_) {
    return false;
  }
};

// FlipHTML5 publie une miniature de la couverture sous <livre>/files/shot.jpg
const couvertureFlipHtml5 = (lien) => {
  const m = String(lien).match(/^https:\/\/online\.fliphtml5\.com\/([^/]+)\/([^/#?]+)/i);
  return m ? `https://online.fliphtml5.com/${m[1]}/${m[2]}/files/shot.jpg` : null;
};

const booleen = (v) => v === true || v === 'true';

exports.listerRevues = async (req, res, next) => {
  try {
    const revues = await Revue.find({ actif: true }).sort({ ordre: 1, createdAt: -1 }).lean();
    res.json(revues);
  } catch (err) { next(err); }
};

exports.listerToutesRevues = async (req, res, next) => {
  try {
    const revues = await Revue.find().sort({ ordre: 1, createdAt: -1 }).lean();
    res.json(revues);
  } catch (err) { next(err); }
};

exports.creerRevue = async (req, res, next) => {
  try {
    const titre = (req.body.titre || '').trim();
    if (!titre) return res.status(400).json({ message: 'Titre requis' });
    const couverture = (req.body.couverture || '').trim();
    if (couverture && !urlValide(couverture)) {
      return res.status(400).json({ message: 'Lien de couverture invalide (https requis)' });
    }

    const donnees = {
      titre,
      description: req.body.description || '',
      ordre: Number(req.body.ordre) || 0,
      actif: req.body.actif === undefined ? true : booleen(req.body.actif),
    };

    if (req.file) {
      const fichier = bucket().openUploadStream(req.file.originalname, {
        metadata: { contentType: 'application/pdf' },
      });
      await new Promise((resolve, reject) => {
        Readable.from(req.file.buffer).pipe(fichier).on('finish', resolve).on('error', reject);
      });
      Object.assign(donnees, {
        type: 'pdf',
        fichierPdf: fichier.id,
        taillePdf: req.file.size,
        couverture: couverture || null,
      });
    } else {
      const lien = (req.body.lien || '').trim();
      if (!urlValide(lien)) {
        return res.status(400).json({ message: 'Lien https ou fichier PDF requis' });
      }
      Object.assign(donnees, {
        type: 'lien',
        lien,
        couverture: couverture || couvertureFlipHtml5(lien),
      });
    }

    const revue = await Revue.create(donnees);
    res.status(201).json(revue);
  } catch (err) { next(err); }
};

exports.modifierRevue = async (req, res, next) => {
  try {
    const revue = await Revue.findById(req.params.id);
    if (!revue) return res.status(404).json({ message: 'Revue introuvable' });

    const { titre, description, ordre, actif, lien, couverture } = req.body;
    if (titre !== undefined) {
      if (!String(titre).trim()) return res.status(400).json({ message: 'Titre requis' });
      revue.titre = String(titre).trim();
    }
    if (description !== undefined) revue.description = description;
    if (ordre !== undefined) revue.ordre = Number(ordre) || 0;
    if (actif !== undefined) revue.actif = booleen(actif);
    if (lien !== undefined && revue.type === 'lien') {
      if (!urlValide(lien)) return res.status(400).json({ message: 'Lien https invalide' });
      revue.lien = String(lien).trim();
    }
    if (couverture !== undefined) {
      if (couverture && !urlValide(couverture)) {
        return res.status(400).json({ message: 'Lien de couverture invalide (https requis)' });
      }
      revue.couverture = couverture || (revue.type === 'lien' ? couvertureFlipHtml5(revue.lien) : null);
    }
    await revue.save();
    res.json(revue);
  } catch (err) { next(err); }
};

exports.supprimerRevue = async (req, res, next) => {
  try {
    const revue = await Revue.findByIdAndDelete(req.params.id);
    if (!revue) return res.status(404).json({ message: 'Revue introuvable' });
    if (revue.fichierPdf) {
      await bucket().delete(revue.fichierPdf).catch(() => {});
    }
    res.json({ success: true });
  } catch (err) { next(err); }
};

// Diffuse le PDF depuis GridFS (le téléphone le garde ensuite en cache local)
exports.telechargerPdf = async (req, res, next) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) return res.status(404).json({ message: 'Revue introuvable' });
    const revue = await Revue.findOne({ _id: req.params.id, actif: true, type: 'pdf' }).lean();
    if (!revue || !revue.fichierPdf) return res.status(404).json({ message: 'PDF introuvable' });
    res.set('Content-Type', 'application/pdf');
    if (revue.taillePdf) res.set('Content-Length', String(revue.taillePdf));
    res.set('Cache-Control', 'public, max-age=86400');
    bucket()
      .openDownloadStream(revue.fichierPdf)
      .on('error', (e) => (res.headersSent ? res.end() : next(e)))
      .pipe(res);
  } catch (err) { next(err); }
};

exports._interne = { urlValide, couvertureFlipHtml5 };
