// Répare les images de couverture dont l'URL est imbriquée
// ("https://agridigitale.net/storage/https://agridigitale.com/storage/...") : le site renvoie du HTML, pas l'image.
require('dotenv').config({ path: require('path').resolve(__dirname, '../.env') });
const mongoose = require('mongoose');
const Article = require('../src/models/Article');
const { urlAbsolue } = require('../src/services/rss.service');

(async () => {
  await mongoose.connect(process.env.MONGO_URI);
  const articles = await Article.find({ image: { $regex: '/storage/https?://', $options: 'i' } }).select('_id titre image');
  console.log(`${articles.length} articles à corriger`);
  for (const a of articles) {
    const image = urlAbsolue(a.image);
    await Article.updateOne({ _id: a._id }, { $set: { image } });
    console.log(`✓ ${a.titre.slice(0, 50)} -> ${image}`);
  }
  await mongoose.disconnect();
})().catch((e) => { console.error(e); process.exit(1); });
