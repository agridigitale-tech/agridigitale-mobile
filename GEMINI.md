# RÈGLES DE DÉVELOPPEMENT & SÉCURITÉ GOOGLE PLAY — AGRIDIGITALE

Ce document définit les règles impératives à respecter pour le projet mobile AgriDigitale, particulièrement avant toute génération de bundle Android (`.aab`) pour publication sur le Google Play Store.

---

## 1. Règles Strictes de Sécurité & Politiques Google Play

Avant de générer ou valider un `.aab`, vérifier **systématiquement** les points suivants :

### A. Permissions Sensibles & Stockage (Photo & Video Permissions Policy)
- **INTERDIT :** Ne JAMAIS ajouter ni autoriser les permissions d'accès large aux médias ou au stockage :
  - `android.permission.READ_MEDIA_IMAGES`
  - `android.permission.READ_MEDIA_VIDEO`
  - `android.permission.READ_EXTERNAL_STORAGE`
  - `android.permission.WRITE_EXTERNAL_STORAGE`
  - `android.permission.MANAGE_EXTERNAL_STORAGE`
- **OBLIGATION :** La sélection de photo (avatar, photos de produits admin) DOIT impérativement passer par le Photo Picker natif d'AndroidX (`ActivityResultContracts.PickVisualMedia`).
- Les balises `tools:node="remove"` doivent être conservées dans `AndroidManifest.xml` ainsi que le bloc de nettoyage post-evaluation dans `android/app/build.gradle.kts`.

### B. Géolocalisation & Services au Premier Plan (Règles 2026/2027)
- **INTERDIT :** Ne pas intégrer `geolocator` ou `geocoding` tant que la fonctionnalité n'est pas indispensable. La météo utilise la recherche Open-Meteo et la carte interactive SVG sans requérir le GPS matériel.
- **INTERDIT :** Ne JAMAIS déclarer `android:foregroundServiceType="location"` ou `android.permission.ACCESS_FINE_LOCATION` sans une déclaration formelle justifiée avec démonstration vidéo sous peine de rejet immédiat.

### C. Réseau Local & Contacts (Règles Google Play 29 oct. 2026)
- **INTERDIT :** Ne JAMAIS ajouter `NEARBY_WIFI_DEVICES` ou `WRITE_CONTACTS` / `READ_CONTACTS`. L'application ne gère pas d'objets connectés locaux ni de carnet d'adresses.

### D. Niveau d'API Cible (Target SDK)
- `targetSdkVersion` et `compileSdkVersion` doivent être >= 34 (actuellement configurés à 36).
- `minSdkVersion` est fixé à 24 (Android 7.0+).

### E. Trafic Réseau Chiffré (HTTPS)
- `android:usesCleartextTraffic="false"` DOIT être maintenu dans `android/app/src/main/AndroidManifest.xml`.
- Tout appel d'API vers le backend ou proxy d'images DOIT utiliser HTTPS (`https://agridigitale-mobile.onrender.com/api` et URL sécurisées).

### F. Suppression de Compte & Données Utilisateur
- Google Play exige obligatoirement une procédure de suppression de compte :
  - **In-App :** Écran Paramètres > "Supprimer mon compte" connecté à l'endpoint `DELETE /auth/supprimer-compte`.
  - **Lien Web :** La page `suppression_compte.html` hébergée sur le domaine web officiel.

### G. Politique de Confidentialité (Privacy Policy)
- Le lien vers la politique de confidentialité (`https://agridigitale.net/politique-de-confidentialite`) DOIT être accessible dans l'application (`Paramètres` et `À propos`) et rester actif (réponse HTTP 200).

### H. Télémétrie et Données (Data Safety)
- L'identifiant appareil doit rester un UUID v4 généré localement dans SharedPreferences.
- Ne JAMAIS collecter les identifiants matériels (IMEI, IMSI, adresse MAC, Android ID) sans déclaration explicite.

---

## 2. Procédure de Génération d'un Nouveau AAB

Pour générer une nouvelle version (ex: `2.1.2` build `26`) :

1. Lancer impérativement le script automatisé qui exécute l'audit de sécurité pré-build :
   ```bash
   ./AgriDigitale/build_aab.sh <versionName> <versionCode>
   ```
   *Exemple : `./AgriDigitale/build_aab.sh 2.1.2 26`*
2. Vérifier que l'audit de sécurité passe à 100% sans avertissement bloquant.
3. Le fichier final est archivé dans : `AgriDigitale/playstore-publication/AgriDigitale-v<versionName>+<versionCode>.aab`.
4. Vérifier que la signature RSA SHA384 (`agridigitale-upload`) est bien appliquée.

---

## 3. Architecture Quiz Aventure On-Demand & Stratégie de Publication (Règle Officielle)

Afin d'offrir une expérience de jeu mobile 3D ultra-vivante tout en évitant de surcharger le bundle Google Play Store (conserver une taille de téléchargement initiale légère d'environ 25-30 Mo) :

### A. Répartition Embarqué vs Serveur
- **Les 4 filières sont présentes dès l'installation :** Maraîchage, Vivrier, Médicinales & Aromatiques, Pérennes & Rente.
- **Seul le Niveau 1 est embarqué localement :** Les données techniques, questions et visuels 3D du Niveau 1 sont inclus dans les assets de l'application (`assets/`).
- **Niveaux supérieurs sur le serveur (On-Demand) :** Les niveaux suivants (Niveaux 2 à 10) et leurs médias sont hébergés sur le serveur/CDN sécurisé HTTPS.

### B. Téléchargement Transparent en Arrière-Plan (Style TikTok / Mobile Games)
- Dès que le joueur progresse ou termine un niveau $N$, un service de préchargement silencieux (`QuizAssetPrefetchService`) télécharge discrètement en arrière-plan le pack du niveau $N+1$.
- Le joueur ne perçoit aucun temps de chargement bloquant.
- Les données et images téléchargées sont stockées dans le cache privé de l'application (`getApplicationDocumentsDirectory()`), ne requérant aucune permission sensible de stockage Android.
- Une fois préchargé, chaque niveau est **100% jouable hors-ligne**, même sans connexion internet dans les champs.

### C. Directive Visuelle : Zéro Texte sur les Images
- Les images (Héros, Étapes, Crises, Diagnostics, Badges) doivent être **dépourvues de tout texte, lettre ou chiffre incrusté**.
- Tous les textes (titres, numéros d'étape, consignes, options) sont rendus dynamiquement en Flutter via des widgets `Text` et la police Poppins.

### D. Objectif de Publication Google Play (Deadline : Vendredi)
- **Objectif prioritaire :** Avoir le jeu codé, testé, packagé en `.aab` et soumis sur le Google Play Store avant vendredi.
- **Périmètre de livraison pour vendredi :**
  1. Les 4 filières opérationnelles.
  2. Niveau 1 complet avec de superbes visuels 3D générés par l'IA au fur et à mesure du renouvellement des quotas.
  3. Moteur de jeu complet (Living Map animée, Combat contre le Boss, Écran de Victoire, Ma Ferme, Effets sonores rivière & oiseaux).
  4. Service de préchargement transparent en place pour aspirer la suite des niveaux.
  5. Continuer à générer et déployer les niveaux suivants sur le serveur de façon continue après la mise en ligne.

---

## 4. Spécifications Officielles du Flux & des Écrans (Simulateur Agricole)

Le flux de jeu et la structure des écrans ont été officiellement arrêtés et consignés dans [`FLUX_ET_STRUCTURE_JEUX.md`](FLUX_ET_STRUCTURE_JEUX.md) :
1. **Écran 1 : Hub des Filières (Accueil)** — Header (Grade, XP, Avatar, Trophée), 4 Cartes Filières, Barre de navigation basse.
2. **Écran 2 : Sélection de la Spéculation** — Cartes avec Héros 16:9, Capital départ requis (FCFA), Rendement cible, bouton Démarrer/Continuer.
3. **Écran 3 : Roadmap des 8 Étapes** — Bandeau fixe KPIs (Trésorerie FCFA, Santé %, Rendement t/ha), parcours 8 étapes étoilées, alertes Missions Crise.
4. **Écran 4 : Gameplay Quiz & Mission Crise** — 10 questions illustrées 3D WebP, agronome animé, bulle TTS, 4 cartes bois, jokers, feedback immédiat.
5. **Écran 5 : Récompense & Bilan** — Double mode : Mode A (fin d'étape, plante grandit, XP) et Mode B (fin d'étape 8, compte d'exploitation simplifié FCFA, verdict rentabilité).
6. **Écran 6 (Modale) : Compétition & Statistiques** — Onglet 1 (Classement National/Région/Amis par XP et Marge FCFA) + Onglet 2 (Radar 4 filières, Taux réussite, Vitrine Badges).


