# FLUX ET STRUCTURE DES ÉCRANS DU JEU AGRIDIGITALE (SIMULATEUR AGRICOLE)

> **Document de Référence Officiel**  
> Validé le 20 novembre 2026. À utiliser pour l'implémentation de la nouvelle architecture du jeu.

---

## 1. Vue d'Ensemble du Flux Joueur

```
[1. Hub des Filières] ──(Modale Trophée)──> [6. Compétition & Statistiques]
       │
       ▼
[2. Catalogue des Spéculations] (ex: Maraîchage > Tomate, Piment...)
       │
       ▼
[3. Roadmap des 8 Étapes] (Parcours visuel sinueux + KPIs de la parcelle)
       │
       ▼
[4. Interface Quiz / Mission Crise] (10 questions illustrées 3D WebP + Alertes urgentes)
       │
       ▼
[5. Écran de Récompense & Bilan] (XP, Passage de Grade, Compte d'exploitation FCFA)
```

---

## 2. Spécifications Détaillées des Écrans

### Écran 1 : Hub des Filières (Accueil du Jeu)
Cet écran sert de tableau de bord principal dès l'ouverture du jeu.
- **Barre supérieure (Header global) :**
  - Avatar du joueur.
  - Titre du Grade actuel (ex. *Chef d'Exploitation*).
  - Jauge d'XP globale vers le grade suivant.
  - Icône Trophée (ouvre directement la modale **Écran 6 : Compétition & Stats**).
- **Corps de l'écran (4 grandes cartes verticales ou grille 2×2) :**
  - **Niveau 1 — Maraîchage de contre-saison :** Badge difficulté, durée du cycle (60-90j), taux de complétion (ex. 2/5 cultures maîtrisées).
  - **Niveau 2 — Cultures vivrières :** Même structure (Maïs, Riz, Manioc...).
  - **Niveau 3 — Plantes médicinales & aromatiques :** Même structure (Gingembre, Curcuma...).
  - **Niveau 4 — Cultures pérennes de rente :** Même structure (Cacao, Café, Palmier à huile...).
- **Barre inférieure (Tab Bar persistante) :**
  1. *Exploitation* (Accueil / Hub).
  2. *Carnet d'Agronome* (Fiches techniques & diagnostics sauvegardés).
  3. *Classement* (Raccourci vers la compétition).

---

### Écran 2 : Sélection de la Spéculation (Ex. : Maraîchage)
S'affiche lorsqu'on clique sur une filière depuis le Hub.
- **En-tête :**
  - Bouton retour vers le Hub.
  - Titre de la filière sélectionnée.
  - Filtre rapide d'affichage : `[Toutes]`, `[En cours]`, `[Terminées]`.
- **Liste des cartes de cultures (Tomate, Piment, Oignon, Concombre, Gombo) :**
  - **Visuel :** Image « Héros » (format 16:9) de la culture en haut de la carte (`assets/images/designquizz/heros/<culture>_hero.webp`).
  - **Infos clés :** Nom de la culture, Capital de départ requis (ex. *500 000 FCFA*), Rendement cible estimé (ex. *30 t/ha*).
  - **Bouton d'action dynamique :**
    - *« Démarrer un projet »* (si nouvelle culture).
    - *« Continuer (Étape 4/8) »* avec barre de progression verte (si projet déjà entamé).

---

### Écran 3 : La Roadmap des 8 Étapes (Ex. : Tomate)
Le cœur visuel de la progression du projet agricole sous forme de parcours sinueux.
- **Tableau de bord de la parcelle (Bandeau fixe en haut) :**
  - **Trésorerie :** Solde actuel en FCFA (capital initial déduit des charges et complété des gains).
  - **Santé de la culture :** Jauge dynamique de 0 à 100 % (Verte > 70 %, Orange 40-70 %, Rouge < 40 %).
  - **Rendement projeté :** Estimation dynamique en t/ha qui évolue selon la pertinence des réponses du joueur.
- **Parcours sinueux vertical (Style carte d'aventure) :**
  - **Les 8 Nœuds d'étapes :**
    - Étape 1 : Choix et analyse du terrain
    - Étape 2 : Préparation du sol et irrigation
    - Étape 3 : Choix des semences et pépinière
    - Étape 4 : Mise en terre / Repiquage
    - Étape 5 : Entretien et fertilisation
    - Étape 6 : Pollinisation et fructification
    - Étape 7 : Récolte et conservation
    - Étape 8 : Commercialisation et vente
  - **États visuels des nœuds :**
    - *Terminé :* Cercle vert + 1 à 3 étoiles dorées obtenues (cliquable pour rejouer et améliorer son score).
    - *Actif (Niveau en cours) :* Cercle doré pulsant avec bouton « Jouer (0/10) ».
    - *Verrouillé :* Cercle grisé avec cadenas (se débloque dès que l'étape précédente atteint au moins 60 % de réussite).
- **Nœuds « Mission Crise » intercalés :**
  - Icône d'alerte rouge clignotante entre deux étapes (ex. entre l'étape 5 et 6).
  - S'active aléatoirement ou par scénario pour tester la réactivité du joueur (Ravageurs, Sécheresse, Panne motopompe).

---

### Écran 4 : Interface Gameplay Quiz & Mission Crise
L'arène de jeu où le joueur relève les défis techniques de l'étape.
- **Header HUD :** Solde FCFA, Vies (3 Cœurs battants ❤️❤️❤️), Étape en cours, Jauge de question (ex. Question 3/10) et Chrono (⏱️ 00:25).
- **Scène Visuelle Centrale :**
  - Cadre 3D inclinée affichant le visuel agronomique HD sans texte (`assets/images/designquizz/etapes/maraichage/tomate/MAR_TOM_Ex_Qy.webp`).
  - Agronome animé (pointant ou avec loupe).
  - Bouton TTS (Synthèse vocale pour lecture de la question).
- **Bulle de Question :** Contexte de terrain court + Question agronomique précise.
- **Grille des Réponses :** 4 cartes d'options en bois sculpté (2x2 ou verticales), halo vert fluo au toucher.
- **Jokers d'aide :** Boutons *50/50* et *Indice agronome 💡*.
- **Feedback & Explication :** Révélation immédiate (Vert/Rouge) avec explication agronomique détaillée qui glisse du bas de l'écran.

---

### Écran 5 : Écran de Récompense & Bilan de Récolte
Cet écran possède **deux modes d'affichage distincts** selon le moment du jeu :

#### Mode A — Fin d'une Étape intermédiaire (Étapes 1 à 7) :
- Illustration dynamique de la plante qui grandit et passe au stade phénologique suivant.
- Résumé chiffré : Score (ex. 8/10), XP gagnés (+120 XP), Impact sur la santé de la culture (%) et le rendement estimé (t/ha).
- Animation de passage de Grade (si franchissement de seuil d'XP) : Apparition du nouveau badge avec animation éclatante.
- Bouton d'action : *« Passer à l'Étape suivante »*.

#### Mode B — Bilan Final de Récolte (Après validation de l'Étape 8) :
- **Compte d'exploitation simplifié (Ticket de caisse agricole) :**
  - Rendement final obtenu (kg) × Prix de vente négocié (FCFA/kg) = **Chiffre d'Affaires Brut (FCFA)**.
  - Moins : Coûts des intrants, main-d'œuvre et gestion des crises = **Charges Totales (FCFA)**.
  - Résultat net = **Marge Nette Réelle (FCFA)**.
- **Verdict de rentabilité :**
  - *Projet Très Rentable* / *Équilibre* / *Déficitaire*.
  - Conseil agronomique et financier personnalisé analysant ce qui a coûté cher ou généré du bonus.
- **Boutons d'action :**
  - *« Exporter la fiche projet (PDF) »*.
  - *« Choisir une nouvelle culture »*.

---

### Écran 6 (Modale Superposée) : Compétition & Statistiques
Accessible en appuyant sur l'icône Trophée (Hub) ou via la Tab Bar. Fenêtre modale avec 2 onglets :

#### Onglet 1 — Compétition (Classement) :
- **Filtres géographiques & sociaux :** `[National (Togo)]`, `[Par Région]`, `[Entre Amis]`.
- **Double critère de tri :**
  - Classement par **XP Globale** (Expertise agronomique).
  - Classement par **Meilleure Marge Nette FCFA** (Rentabilité économique).
- **Affichage :**
  - Podium Top 3 stylisé en haut (Or, Argent, Bronze).
  - Liste défilante des joueurs avec la position exacte du joueur mise en surbrillance verte.

#### Onglet 2 — Statistiques Statiques (Profil de l'Agronome) :
- **Indicateurs globaux :**
  - Taux de bonnes réponses global (%).
  - Nombre total de campagnes agricoles terminées.
  - Nombre de crises résolues sans perte de récolte.
- **Graphique Radar (4 axes de maîtrise) :**
  - Maraîchage.
  - Vivrier.
  - Médicinales & Aromatiques.
  - Cultures pérennes de rente.
- **Vitrine des Badges & Trophées :**
  - Les 4 badges de grades (Débloqués en couleurs vives, verrouillés en silhouette grise).
  - Trophées spéciaux de haut niveau (ex. *« Zéro Perte Post-Récolte »*, *« Maître de l'Irrigation »*, *« Négociateur d'Or »*).

---

## 3. Statut des Actifs Multimédias Associés

- **Images de questions Tomate :** 70 visuels convertis en `.webp` prêts dans `designquizz/etapes/maraichage/tomate/`.
- **Images Héros :** Présentes en `.webp` dans `designquizz/heros/` (ex. `tomate_hero.webp`, `piment.webp`, `oignon.webp`...).
- **Images de Crises & Diagnostics :** Préparées dans `designquizz/crises/` et `designquizz/diagnostics/`.
