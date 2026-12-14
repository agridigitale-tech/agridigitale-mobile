// src/controllers/banniere.controller.js
const Banniere = require('../models/Banniere');

// Récupérer les bannières actives pour le carousel (utilisateurs)
// Seules les bannières actives ET dans la plage de dates sont retournées
exports.listerBannieres = async (req, res, next) => {
  try {
    const now = new Date();
    const bannieres = await Banniere.find({
      actif: true,
      dateDebut: { $lte: now },
      dateFin: { $gte: now },
    })
      .select('-donneesImage')
      .sort({ ordre: 1 })
      .limit(10)
      .lean();
    res.json(bannieres);
  } catch (err) { 
    next(err); 
  }
};

// Admin : récupérer TOUTES les bannières (actives et inactives)
exports.listerToutesBannieres = async (req, res, next) => {
  try {
    const bannieres = await Banniere.find().sort({ ordre: 1 });
    res.json(bannieres);
  } catch (err) { 
    next(err); 
  }
};

exports.creerBanniere = async (req, res, next) => {
  try {
    let imageUrl;
    let donneesImage = null;
    let typeMime = null;
    if (req.file) {
      imageUrl = `/uploads/${req.file.filename}`;
      try {
        const fs = require('fs');
        const buffer = fs.readFileSync(req.file.path);
        donneesImage = buffer.toString('base64');
        typeMime = req.file.mimetype;
      } catch (errFs) {
        console.warn('[Banniere] Impossible de lire le fichier pour persistence:', errFs.message);
      }
    } else if (req.body.image) {
      imageUrl = req.body.image;
    } else {
      return res.status(400).json({ message: 'Image requise' });
    }
    const dateDebut = req.body.dateDebut ? new Date(req.body.dateDebut) : new Date();
    const dateFin = req.body.dateFin ? new Date(req.body.dateFin) : new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);

    // Validation : date de fin doit être après date de début
    if (dateFin <= dateDebut) {
      return res.status(400).json({ message: 'La date de fin doit être après la date de début' });
    }
    const isBoostee = req.body.boostee === 'true' || req.body.boostee === true;
    if (isBoostee) {
      await Banniere.updateMany({}, { $set: { boostee: false } });
    }
    const banniere = await Banniere.create({
      ...req.body,
      image: imageUrl,
      donneesImage,
      typeMime,
      actif: req.body.actif === 'true' || req.body.actif === true,
      boostee: isBoostee,
      ordre: req.body.ordre ? Number(req.body.ordre) : 0,
      dateDebut,
      dateFin,
    });
    res.status(201).json(banniere);
  } catch (err) {
    next(err);
  }
};

// Admin : modifier les dates, l'ordre et le lien d'une bannière existante
exports.modifierBanniere = async (req, res, next) => {
  try {
    const mongoose = require('mongoose');
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({ message: 'ID de bannière invalide' });
    }

    const { dateDebut, dateFin, ordre, lien, actif, boostee } = req.body;
    const debut = dateDebut ? new Date(dateDebut) : undefined;
    const fin = dateFin ? new Date(dateFin) : undefined;

    // Validation : date de fin doit être après date de début
    if (debut && fin && fin <= debut) {
      return res.status(400).json({ message: 'La date de fin doit être après la date de début' });
    }
    const update = {};
    if (debut) update.dateDebut = debut;
    if (fin) update.dateFin = fin;
    if (ordre !== undefined) update.ordre = Number(ordre);
    if (lien !== undefined) update.lien = lien;
    if (actif !== undefined) update.actif = actif === 'true' || actif === true;
    // Prolonger une bannière désactivée par le cron d'expiration la réactive
    // (l'admin n'a pas d'autre moyen de la remettre en ligne)
    else if (fin && fin > new Date()) update.actif = true;
    if (boostee !== undefined) {
      const isBoostee = boostee === 'true' || boostee === true;
      update.boostee = isBoostee;
      if (isBoostee) {
        await Banniere.updateMany({ _id: { $ne: req.params.id } }, { $set: { boostee: false } });
      }
    }

    console.log('[Banniere] Modification ID:', req.params.id, 'Update:', update);
    const banniere = await Banniere.findByIdAndUpdate(req.params.id, update, { new: true });
    if (!banniere) return res.status(404).json({ message: 'Bannière introuvable' });
    res.json(banniere);
  } catch (err) {
    next(err);
  }
};

// Admin : activer / désactiver l'option booster d'une bannière
exports.toggleBooster = async (req, res, next) => {
  try {
    const mongoose = require('mongoose');
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({ message: 'ID de bannière invalide' });
    }
    const banniere = await Banniere.findById(req.params.id);
    if (!banniere) return res.status(404).json({ message: 'Bannière introuvable' });

    const nouvelEtat = req.body.boostee !== undefined
      ? (req.body.boostee === 'true' || req.body.boostee === true)
      : !banniere.boostee;

    if (nouvelEtat) {
      // Une seule bannière boostée active : désactive les autres
      await Banniere.updateMany({ _id: { $ne: req.params.id } }, { $set: { boostee: false } });
    }
    banniere.boostee = nouvelEtat;
    await banniere.save();

    console.log(`[Banniere] Toggle booster ID: ${req.params.id} -> ${nouvelEtat}`);
    res.json(banniere);
  } catch (err) {
    next(err);
  }
};

// Cron : désactive automatiquement les bannières dont la date de fin est dépassée
exports.desactiverBannieresExpirees = async () => {
  try {
    const result = await Banniere.updateMany(
      { actif: true, dateFin: { $lt: new Date() } },
      { $set: { actif: false } }
    );
    if (result.modifiedCount > 0) {
      console.log(`[Banniere] ${result.modifiedCount} bannière(s) expirée(s) désactivée(s)`);
    }
  } catch (err) {
    console.error('[Banniere] Erreur désactivation auto:', err.message);
  }
};

// Admin : supprimer une bannière
exports.supprimerBanniere = async (req, res, next) => {
  try {
    const mongoose = require('mongoose');
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({ message: 'ID de bannière invalide' });
    }
    await Banniere.findByIdAndDelete(req.params.id);
    res.status(204).send();
  } catch (err) { 
    next(err); 
  }
};