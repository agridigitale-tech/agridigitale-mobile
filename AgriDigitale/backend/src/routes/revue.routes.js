const express = require('express');
const multer = require('multer');
const router = express.Router();
const { proteger } = require('../middlewares/auth.middleware');
const { estAdmin } = require('../middlewares/admin.middleware');
const c = require('../controllers/revue.controller');

// PDF gardé en mémoire puis écrit dans GridFS (pas de disque : Render est éphémère)
const uploadPdf = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 50 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    if (file.mimetype === 'application/pdf' && /\.pdf$/i.test(file.originalname)) cb(null, true);
    else cb(Object.assign(new Error('Seuls les fichiers PDF sont autorisés'), { status: 400 }), false);
  },
});

// Erreurs multer (fichier > 50 Mo…) → 400 avec un message lisible au lieu d'une 500
const recevoirPdf = (req, res, next) =>
  uploadPdf.single('pdf')(req, res, (err) => {
    if (err instanceof multer.MulterError) {
      const message = err.code === 'LIMIT_FILE_SIZE' ? 'PDF trop lourd (50 Mo maximum)' : err.message;
      return next(Object.assign(new Error(message), { status: 400 }));
    }
    next(err);
  });

router.get('/', c.listerRevues);
router.get('/admin', proteger, estAdmin, c.listerToutesRevues);
router.get('/:id/pdf', c.telechargerPdf);
router.get('/:id/texte', c.texteRevue);
router.post('/', proteger, estAdmin, recevoirPdf, c.creerRevue);
router.put('/:id', proteger, estAdmin, c.modifierRevue);
router.delete('/:id', proteger, estAdmin, c.supprimerRevue);

module.exports = router;
