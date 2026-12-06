# Prompts & Liste des Images — Étapes Roadmap (Toutes Filières & Spéculations)

Ce document recense toutes les images d'étapes à générer pour les **13 autres spéculations** des 4 filières (en plus de **Tomate** qui est déjà complète), conformément à [`CultureSpeculation.toutes`](AgriDigitale/frontend/frontend/lib/models/quiz_game_models.dart).

> [!IMPORTANT]
> **Règle visuelle (`GEMINI.md`)** : toutes les images doivent être **100 % sans texte, sans lettre, sans chiffre ni logo**.
> **Style recommandé** : rendu 3D coloré lumineux style jeu mobile agricole tropical (lumière chaude du matin, détails réalistes, format carré `1:1` ou `4:3`, optimisé ensuite en `.webp` ≤ 640 px).
> **Dossier cible conseillé** : `AgriDigitale/frontend/frontend/assets/images/designquizz/roadmap/<culture_id>/etape_<1..8>.webp`

---

## État d'avancement global

| Filière | Spéculation (`id`) | Statut images roadmap |
| :--- | :--- | :--- |
| **Maraîchage** | Tomate (`tomate`) | ✅ 8/8 intégrées |
| **Maraîchage** | Piment (`piment`) | ⏳ 0/8 à générer |
| **Maraîchage** | Oignon (`oignon`) | ⏳ 0/8 à générer |
| **Maraîchage** | Concombre (`concombre`) | ⏳ 0/8 à générer |
| **Maraîchage** | Gombo (`gombo`) | ⏳ 0/8 à générer |
| **Vivrier** | Maïs (`mais_hybride`) | ⏳ 0/8 à générer |
| **Vivrier** | Riz (`riz_irrigue`) | ⏳ 0/8 à générer |
| **Vivrier** | Soja (`soja`) | ⏳ 0/8 à générer |
| **Vivrier** | Manioc (`manioc`) | ⏳ 0/8 à générer |
| **Vivrier** | Banane plantain (`banane_plantain`) | ⏳ 0/8 à générer |
| **Médicinales & Aromatiques** | Gingembre (`gingembre`) | ⏳ 0/8 à générer |
| **Médicinales & Aromatiques** | Curcuma (`curcuma`) | ⏳ 0/8 à générer |
| **Pérennes & Rente** | Coton (`coton`) | ⏳ 0/8 à générer |
| **Pérennes & Rente** | Palmier à huile (`palmier_huile`) | ⏳ 0/8 à générer |

**Total restant à générer : 13 spéculations × 8 étapes = 104 images.**

---

## Prompt de base (préfixe commun pour toutes les images)

Copie-colle ce préfixe devant chaque description ci-dessous :

> `3D vibrant mobile game illustration, warm sunny tropical West African farm style, crisp focus, rich textures, no text, no letters, no numbers, no watermark:`

---

## 1. Filière Maraîchage

### 1.1 Piment (`piment`)
*Dossier cible : `assets/images/designquizz/roadmap/piment/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Hands holding rich dark loamy soil over raised garden beds in a sunny tropical field, hoe nearby |
| 2 | Semis et pépinière | `etape_2.webp` | Nursery seedling trays filled with dark compost and tiny green chili pepper sprouts under light shade net |
| 3 | Repiquage | `etape_3.webp` | Farmer hands transplanting a healthy young chili pepper seedling into mulched raised soil bed |
| 4 | Entretien & Paillage | `etape_4.webp` | Watering can sprinkling water onto young green chili pepper plants with straw mulch and drip lines |
| 5 | Floraison et nouaison | `etape_5.webp` | Close-up of chili pepper plant branches with delicate white star-shaped flowers and tiny baby green peppers |
| 6 | Protection des plants | `etape_6.webp` | Agronomist inspecting green chili pepper leaves with magnifying glass, organic neem sprayer in sunny garden |
| 7 | Récolte des piments | `etape_7.webp` | Woven basket overflowing with glossy bright red and orange habanero/chili peppers in a lush field |
| 8 | Vente & Bilan financier | `etape_8.webp` | Colorful West African market stall with crates of fresh red chili peppers and wooden counting abacus |

### 1.2 Oignon (`oignon`)
*Dossier cible : `assets/images/designquizz/roadmap/oignon/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Flat well-raked sandy-loam vegetable beds with fine soil texture in a sunny tropical garden |
| 2 | Semis et pépinière | `etape_2.webp` | Dense rows of thin bright green onion seedlings growing in a neat nursery seedbed |
| 3 | Repiquage | `etape_3.webp` | Hands planting slender green onion seedlings in neat straight rows in moist dark soil |
| 4 | Entretien & Sarclage | `etape_4.webp` | Neat rows of tall green onion stalks being weeded and watered with a watering can |
| 5 | Bulbaison | `etape_5.webp` | Close-up of purple-red onion bulbs beginning to swell at the soil surface with lush green tops |
| 6 | Protection des plants | `etape_6.webp` | Farmer checking healthy green onion leaves for thrips in bright morning sunlight |
| 7 | Récolte et séchage | `etape_7.webp` | Freshly harvested red onions with golden-brown skins drying in wooden crates under an open shed |
| 8 | Vente & Conservation | `etape_8.webp` | Mesh sacks and woven baskets full of cured red onions at a vibrant local market |

### 1.3 Concombre (`concombre`)
*Dossier cible : `assets/images/designquizz/roadmap/concombre/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Rich composted mounds and raised ridges ready for planting in a bright tropical plot |
| 2 | Semis direct | `etape_2.webp` | Hands placing pale cucumber seeds into a small hole in moist dark soil with compost |
| 3 | Levée et éclaircissage | `etape_3.webp` | Vigorous young cucumber seedlings with broad heart-shaped cotyledons emerging from dark soil |
| 4 | Palissage et entretien | `etape_4.webp` | Climbing cucumber vines wrapping tendrils around a neat bamboo and twine trellis, watered gently |
| 5 | Floraison et pollinisation | `etape_5.webp` | Bright yellow cucumber blossoms on green vines with a honeybee pollinating in warm sunlight |
| 6 | Protection des plants | `etape_6.webp` | Healthy broad green cucumber leaves with droplets of morning dew, farmer inspecting cleanly |
| 7 | Récolte des concombres | `etape_7.webp` | Hands harvesting crisp dark-green cucumbers into a wooden crate along a vertical trellis |
| 8 | Vente & Bilan financier | `etape_8.webp` | Freshly washed glossy green cucumbers arranged neatly in market crates with sunny background |

### 1.4 Gombo (`gombo`)
*Dossier cible : `assets/images/designquizz/roadmap/gombo/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Ploughed loamy ridges in a sunlit tropical field with organic manure incorporated |
| 2 | Semis en poquets | `etape_2.webp` | Hands sowing plump round okra seeds into spaced planting pockets in moist soil |
| 3 | Levée et démariage | `etape_3.webp` | Young okra plants with lobed green leaves standing strong in neat rows |
| 4 | Entretien et buttage | `etape_4.webp` | Earthing up soil around sturdy okra stems with a hand hoe in a clean weed-free field |
| 5 | Floraison | `etape_5.webp` | Large creamy-yellow okra flower with deep crimson center blooming on a green stalk |
| 6 | Protection des plants | `etape_6.webp` | Agronomist inspecting young okra pods and leaves in warm daylight, healthy green foliage |
| 7 | Récolte des gombos | `etape_7.webp` | Woven basket filled with tender bright-green ridged okra pods harvested fresh |
| 8 | Vente & Bilan financier | `etape_8.webp` | Bustling tropical market table displaying heaps of fresh green okra pods in baskets |

---

## 2. Filière Vivrier

### 2.1 Maïs (`mais_hybride`)
*Dossier cible : `assets/images/designquizz/roadmap/mais_hybride/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Wide ploughed agricultural field with neat soil furrows under a bright blue tropical sky |
| 2 | Semis en ligne | `etape_2.webp` | Hands dropping golden-yellow corn seeds along a taut planting string in moist soil |
| 3 | Levée et démariage | `etape_3.webp` | Rows of bright green young maize shoots emerging uniformly across a sunny field |
| 4 | Sarclage et fertilisation | `etape_4.webp` | Tall leafy green maize stalks with clean soil between rows and organic compost application |
| 5 | Floraison et épiaison | `etape_5.webp` | Maize plants with golden pollen tassels at the top and silky green ears forming on the stalks |
| 6 | Protection contre chenilles | `etape_6.webp` | Farmer inspecting maize whorl leaves carefully in sunny field, lush healthy crop |
| 7 | Récolte des épis | `etape_7.webp` | Golden ripe corn cobs with husks peeled back in a woven harvest basket |
| 8 | Égrenage et vente | `etape_8.webp` | Open burlap sacks overflowing with shiny golden maize kernels at a sunny grain depot |

### 2.2 Riz (`riz_irrigue`)
*Dossier cible : `assets/images/designquizz/roadmap/riz_irrigue/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Aménagement des casiers | `etape_1.webp` | Flooded terraced rice paddy plots with neat earthen bunds and irrigation water channels |
| 2 | Pépinière de riz | `etape_2.webp` | Lush bright emerald-green rice seedling nursery bed glowing in morning sunlight |
| 3 | Repiquage en ligne | `etape_3.webp` | Hands transplanting bundles of vibrant green rice seedlings into shallow paddy water in neat rows |
| 4 | Gestion de l'eau et entretien | `etape_4.webp` | Clear irrigation water flowing gently into green rice paddies with healthy tillering plants |
| 5 | Montaison et épiaison | `etape_5.webp` | Close-up of tall green rice stalks with emerging pale-green panicles in warm sunlight |
| 6 | Protection des cultures | `etape_6.webp` | Panoramic healthy green rice field with clean bunds and a small scarecrow in the distance |
| 7 | Récolte du paddy | `etape_7.webp` | Heavy golden-yellow rice panicles ready for harvest in a sunlit paddy field |
| 8 | Battage et vente | `etape_8.webp` | Woven mats and clean sacks filled with polished white rice grains and golden paddy |

### 2.3 Soja (`soja`)
*Dossier cible : `assets/images/designquizz/roadmap/soja/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Well-tilled level field with dark crumbly soil under warm morning sun |
| 2 | Semis et inoculation | `etape_2.webp` | Hands sowing round cream-colored soybean seeds into neat shallow furrows |
| 3 | Levée uniforme | `etape_3.webp` | Rows of bright green trifoliate soybean seedlings thriving in a clean field |
| 4 | Entretien et sarclage | `etape_4.webp` | Lush bushy green soybean rows with clean weed-free soil alleys |
| 5 | Floraison et formation des gousses | `etape_5.webp` | Close-up of soybean stems covered with tiny violet-white flowers and young fuzzy green pods |
| 6 | Protection des cultures | `etape_6.webp` | Farmer checking healthy green soybean foliage and root nodules in bright daylight |
| 7 | Récolte à maturité | `etape_7.webp` | Golden-brown mature soybean plants with plump dry pods ready for harvest |
| 8 | Battage et vente | `etape_8.webp` | Wooden bowls and woven sacks overflowing with clean golden-cream soybeans |

### 2.4 Manioc (`manioc`)
*Dossier cible : `assets/images/designquizz/roadmap/manioc/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation des billons | `etape_1.webp` | Large neat earthen mounds and ridges in a sunny tropical savannah field |
| 2 | Préparation des boutures | `etape_2.webp` | Bundle of freshly cut woody cassava stem cuttings with healthy nodes on a wooden table |
| 3 | Plantation des boutures | `etape_3.webp` | Hands inserting a cassava stem cutting at an angle into a moist soil ridge |
| 4 | Entretien et sarclage | `etape_4.webp` | Young cassava plants with palmate green leaves growing vigorously on clean ridges |
| 5 | Développement des tubercules | `etape_5.webp` | Lush tall cassava canopy with rich green foliage shading the soil |
| 6 | Protection phytosanitaire | `etape_6.webp` | Agronomist examining healthy deep-green cassava leaves in warm sunlight |
| 7 | Récolte des tubercules | `etape_7.webp` | Freshly dug thick brown cassava tubers piled beside a harvest basket in the field |
| 8 | Transformation et vente | `etape_8.webp` | Clean baskets of fresh cassava roots and bowls of golden gari at a sunlit market |

### 2.5 Banane plantain (`banane_plantain`)
*Dossier cible : `assets/images/designquizz/roadmap/banane_plantain/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Choix et trouaison | `etape_1.webp` | Deep square planting holes dug in rich humid forest-zone soil with compost nearby |
| 2 | Préparation des rejets | `etape_2.webp` | Healthy trimmed plantain suckers (pif/corms) ready for planting on banana leaves |
| 3 | Mise en terre | `etape_3.webp` | Hands placing a vigorous green plantain sucker into a compost-enriched planting hole |
| 4 | Paillage et entretien | `etape_4.webp` | Young plantain trees surrounded by thick golden-brown dry mulch rings in lush plantation |
| 5 | Floraison et régime | `etape_5.webp` | Tall plantain tree showing a large purple blossom and emerging green plantain fingers |
| 6 | Haubanage et protection | `etape_6.webp` | Bamboo props supporting a heavy fruiting plantain pseudostem in a clean plantation |
| 7 | Récolte des régimes | `etape_7.webp` | Large plump green-yellow plantain bunches freshly harvested on a shaded farm cart |
| 8 | Vente au marché | `etape_8.webp` | Neat rows of big healthy plantain bunches displayed at a vibrant tropical market |

---

## 3. Filière Médicinales & Aromatiques

### 3.1 Gingembre (`gingembre`)
*Dossier cible : `assets/images/designquizz/roadmap/gingembre/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Raised loose sandy-loam beds enriched with dark organic compost under light tropical trees |
| 2 | Préparation des rhizomes | `etape_2.webp` | Plump golden-tan ginger rhizomes with sprouting green buds arranged on a wooden tray |
| 3 | Plantation et paillage | `etape_3.webp` | Hands placing sprouted ginger rhizome pieces into raised soil bed covered with straw mulch |
| 4 | Entretien et ombrage | `etape_4.webp` | Neat rows of slender bright-green ginger shoots growing under light palm-frond shade |
| 5 | Grossissement des rhizomes | `etape_5.webp` | Dense lush green ginger foliage with earthing-up soil around the base |
| 6 | Protection des plants | `etape_6.webp` | Healthy vibrant green ginger leaves being inspected in dappled morning sunlight |
| 7 | Récolte du gingembre | `etape_7.webp` | Freshly dug clusters of fragrant golden ginger rhizomes brushed clean in a woven basket |
| 8 | Séchage et vente | `etape_8.webp` | Clean crates of fresh and sun-dried ginger rhizomes at an aromatic spice stall |

### 3.2 Curcuma (`curcuma`)
*Dossier cible : `assets/images/designquizz/roadmap/curcuma/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Well-drained raised garden beds with rich dark humus in a sunny tropical clearing |
| 2 | Préparation des semenceaux | `etape_2.webp` | Bright orange-fleshed turmeric rhizomes with small green growth buds on a wooden board |
| 3 | Plantation en billons | `etape_3.webp` | Hands planting turmeric rhizomes into moist composted ridges with dry leaf mulch |
| 4 | Entretien et arrosage | `etape_4.webp` | Broad vibrant green turmeric leaves watered gently with a watering can |
| 5 | Floraison et maturation | `etape_5.webp` | Lush turmeric plants with a striking pale-pink and white cone-shaped flower spike |
| 6 | Protection des cultures | `etape_6.webp` | Clean weed-free turmeric plot with healthy broad green foliage in morning sun |
| 7 | Récolte du curcuma | `etape_7.webp` | Woven basket brimming with freshly harvested deep-orange turmeric rhizomes |
| 8 | Transformation et vente | `etape_8.webp` | Fresh turmeric fingers beside a wooden bowl of vibrant golden-orange turmeric powder |

---

## 4. Filière Pérennes & Rente

### 4.1 Coton (`coton`)
*Dossier cible : `assets/images/designquizz/roadmap/coton/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du sol | `etape_1.webp` | Wide ploughed savannah field with long straight ridges under golden morning sun |
| 2 | Semis en ligne | `etape_2.webp` | Hands sowing treated cotton seeds neatly along straight soil ridges |
| 3 | Levée et démariage | `etape_3.webp` | Rows of healthy young green cotton plants spaced evenly on sunlit ridges |
| 4 | Sarclage et buttage | `etape_4.webp` | Clean weed-free cotton rows with sturdy branching green stems |
| 5 | Floraison et capsules | `etape_5.webp` | Cotton plant showing creamy-yellow flowers and plump green cotton bolls |
| 6 | Protection phytosanitaire | `etape_6.webp` | Agronomist inspecting cotton bolls and leaves carefully in bright daylight |
| 7 | Récolte de l'or blanc | `etape_7.webp` | Cotton bushes bursting with fluffy snow-white cotton bolls, woven harvest bag |
| 8 | Classement et vente | `etape_8.webp` | Large clean white bales and sacks of fluffy harvested cotton at a cooperative depot |

### 4.2 Palmier à huile (`palmier_huile`)
*Dossier cible : `assets/images/designquizz/roadmap/palmier_huile/`*

| Étape | Titre | Fichier | Prompt spécifique |
| :---: | :--- | :--- | :--- |
| 1 | Préparation du terrain | `etape_1.webp` | Cleared tropical plantation plot with staked planting lines and cover crop |
| 2 | Pré-pépinière | `etape_2.webp` | Rows of black polybags with sprouting oil palm seedlings under neat shade canopy |
| 3 | Pépinière principale | `etape_3.webp` | Vigorous young oil palm seedlings with glossy green fronds arranged in neat nursery rows |
| 4 | Plantation au champ | `etape_4.webp` | Hands planting a young Tenera oil palm into a wide prepared pit in rich soil |
| 5 | Entretien du rond | `etape_5.webp` | Young oil palm tree with a clean weeded circle around its base and green cover crop |
| 6 | Protection et taille | `etape_6.webp` | Healthy young oil palm grove with neatly pruned lower fronds in bright sunlight |
| 7 | Récolte des régimes | `etape_7.webp` | Heavy bright red-orange fresh fruit bunches of oil palm harvested at the base of the trunk |
| 8 | Extraction et vente | `etape_8.webp` | Fresh red palm fruit bunches beside gleaming golden-red palm oil in clean containers |
