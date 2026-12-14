// Revues et magazines (ex. revue MasterClass) consultables dans l'onglet Revues.
// type 'lien' : page FlipHTML5 (ou autre) chargée directement par le téléphone.
// type 'pdf'  : fichier stocké dans MongoDB GridFS (le disque Render est éphémère).
const mongoose = require('mongoose');

const revueSchema = new mongoose.Schema({
  titre: { type: String, required: true, trim: true },
  description: { type: String, default: '', trim: true },
  type: { type: String, enum: ['lien', 'pdf'], required: true },
  lien: { type: String, default: null },
  fichierPdf: { type: mongoose.Schema.Types.ObjectId, default: null },
  taillePdf: { type: Number, default: null },
  couverture: { type: String, default: null },
  // Texte lu à voix haute dans l'app (extrait du PDF ou collé par l'admin)
  texteAudio: { type: String, default: '' },
  ordre: { type: Number, default: 0 },
  actif: { type: Boolean, default: true },
}, { timestamps: true });

revueSchema.index({ actif: 1, ordre: 1, createdAt: -1 });

module.exports = mongoose.model('Revue', revueSchema);
