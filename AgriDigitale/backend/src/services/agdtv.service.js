//permet de gérer les opérations liées aux données de l'AGDTV

const axios = require('axios');
const VideoAGDTV = require('../models/VideoAGDTV');

// L'API YouTube Search renvoie les titres échappés en HTML (&#39; &amp; &quot;...)
const ENTITES = { amp: '&', quot: '"', apos: "'", lt: '<', gt: '>', nbsp: ' ' };
const decoderEntitesHtml = (texte = '') => String(texte)
  .replace(/&#x([0-9a-f]+);/gi, (_, h) => String.fromCodePoint(parseInt(h, 16)))
  .replace(/&#(\d+);/g, (_, d) => String.fromCodePoint(Number(d)))
  .replace(/&([a-z]+);/gi, (m, n) => ENTITES[n.toLowerCase()] ?? m);

const synchroniserVideos = async () => {
  try {
    const { data } = await axios.get('https://www.googleapis.com/youtube/v3/search', {
      params: {
        key: process.env.YOUTUBE_API_KEY,
        channelId: process.env.YOUTUBE_CHANNEL_ID,
        part: 'snippet',
        order: 'date',
        maxResults: 15,
        type: 'video',
      },
    });

    for (const item of data.items) {
      await VideoAGDTV.findOneAndUpdate(
        { idYoutube: item.id.videoId },
        {
          titre: decoderEntitesHtml(item.snippet.title),
          vignette: item.snippet.thumbnails.high.url,
          datePublication: item.snippet.publishedAt,
        },
        { upsert: true }
      );
    }
    console.log(' Vidéos AGDTV synchronisées');
  } catch (err) {
    console.error(' Erreur AGDTV :', err.message);
  }
};

module.exports = { synchroniserVideos, decoderEntitesHtml };
