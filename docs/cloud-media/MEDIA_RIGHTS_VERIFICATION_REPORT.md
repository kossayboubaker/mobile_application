# Rapport de vérification des droits média — LOT 1 (inventaire Pinterest)

- Date : 24/12/2026
- Périmètre : audit des **406 enregistrements Pinterest** de l'inventaire existant et contrôle de cohérence des **120 clips wger locaux** déjà présents dans le projet.
- Mode : analyse documentaire et lecture seule. **Aucune collecte Pinterest n'a été relancée, aucun Pin n'a été ouvert, aucune vidéo n'a été téléchargée, aucune ressource cloud n'a été créée ou modifiée.**
- Livrable machine associé : `docs/cloud-media/AUTHORIZED_MEDIA_CATALOG.json`
- Statut global : **0 média autorisé pour hébergement/réutilisation en production; 0 vidéo Pinterest importée; toutes les références Pinterest sont conservées en métadonnées uniquement.**

> **Mise à jour 24/12/2026 — migration Pinterest → Backblaze B2** : les comptages et statuts de droits restent inchangés (279 `permission_required`, 127 `pending_verification`, 0 autorisé). Voir `docs/cloud-media/PINTEREST_B2_LOT_1_RIGHTS.md` et l'inventaire normalisé `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json`.

---

## 1. Sources et limites de l'audit

### 1.1 Sources utilisées

1. Inventaire sauvegardé : `C:/Users/kossa/AppData/Local/Temp/sport_energy_check/profile_cards_progress.json`
   - `tabUrl` : `https://www.pinterest.com/kossayboubaker45/_pins/`
   - `savedAt` : `2026-12-24T17:17:36.751Z`
   - `count` : 406 cartes.
2. Catalogue local wger : `data/processed/video_catalog.json` (120 clips).
3. Manifeste de téléchargement : `data/manifests/wger_videos_downloaded.json`.
4. Registres de licences : `docs/data/DATA_SOURCE_REGISTER.md`, `docs/data/DATASET_LICENSES.md`.
5. Documents de référence du projet : rapports Phase 5 et rapport de collecte Pinterest existant.

### 1.2 Limites explicites

- Aucun accès réseau à Pinterest n'a été effectué dans ce lot; aucune nouvelle navigation, aucun tableau ni Pin individuel n'a été inspecté.
- Le Pin de référence `1139551511991992325` mentionné dans le prompt d'origine **n'est pas présent** dans les 406 enregistrements de l'inventaire sauvegardé; il n'a pas été consulté dans ce lot et n'a donc pas été ajouté au catalogue.
- L'inventaire sauvegardé compte 406 Pins uniques accessibles dans le flux `_pins/`; le profil public avait affiché 431 Pins lors d'une observation antérieure, soit 25 non capturés dans ce flux. Ces 25 éléments ne sont pas inventés ni inclus.
- Les indices de catégorie et de créateur sont extraits des titres visibles (`aria`) et sont **heuristiques**, non vérifiés visuellement.
- Aucune vidéo n'a été téléchargée ou analysée; aucune preuve de licence n'a été trouvée pour un Pin.

---

## 2. Inventaire quantitatif des 406 Pins

### 2.1 Intégrité de l'inventaire conservé

| Indicateur | Valeur vérifiée |
|---|---:|
| Enregistrements totaux conservés | **406** |
| Identifiants Pin uniques | **406** |
| URLs Pinterest originales uniques (`https://www.pinterest.com/pin/<id>/`) | **406** |
| Cartes avec durée affichée | **279** |
| Cartes sans durée affichée | **127** |
| Cartes avec vignette (`img`) non vide | **403** |
| Cartes sans vignette | **3** |
| URLs de vignette non vides uniques | **399** |
| Groupes de vignettes partagées | **3 groupes** (une signature ×3, deux signatures ×2, soit 4 répétitions) |
| Titre strictement « Sans titre » | **94** |
| Titre « Instagram » | **9** |
| Titre « DEMIC » | **4** |
| Titres visibles uniques après nettoyage du préfixe `Page d’Épingle` | **273** |
| Cartes avec au moins un indice textuel d'exercice | **256** |
| Cartes sans indice textuel d'exercice | **150** |

### 2.2 Durées affichées (279 cartes)

- Durée minimale : 4 s; maximale : 99 s; médiane : 30 s.
- Répartition : ≤ 15 s : 26; 16–30 s : 121; 31–60 s : 122; > 60 s : 10.
- 62 des 94 cartes « Sans titre » affichent malgré tout une durée; 32 n'en affichent pas.
- La présence d'une durée est un indice de vidéo, **pas une preuve que le fichier est téléchargeable ni réutilisable**.

### 2.3 Doublons potentiels

- Aucun doublon d'identifiant ou d'URL Pinterest dans l'inventaire (406/406 uniques).
- Trois signatures de vignette sont partagées par plusieurs cartes : `f439…` (×3), `9ada…` (×2), `1875…` (×2). Cela signale seulement un doublon potentiel de visuel; aucune vidéo n'a été examinée pour confirmer un doublon de contenu.
- Le catalogue JSON conserve les 406 cartes, y compris les 3 sans vignette.

---

## 3. Qualité et exploitation des métadonnées

### 3.1 Titres et contenus non exploitables

- 94 Pins sont intitulés « Sans titre », 9 « Instagram », 4 « DEMIC ».
- Une heuristique de titres génériques/promotionnels/non exploitables (mots-clés `sans titre`, `instagram`, `facebook`, `youtube`, `reel`, `follow`, `promo`, etc.) a identifié **165 cartes** dans une première passe d'analyse; ce chiffre est un indice de tri, pas une classification de contenu.
- 273 titres uniques subsistent après nettoyage; certains décrivent des liens Facebook Reels, YouTube, des marques ou des rendez-vous de promotion.

### 3.2 Indices de thème musculaire (heuristiques, multi-étiquettes)

Sur les 406 titres, 256 contiennent au moins un mot-clé de thème. Les comptages ci-dessous se recoupent (un même titre peut citer plusieurs groupes) et ne constituent **pas** une validation de l'exercice montré :

| Indice textuel | Cartes concernées |
|---|---:|
| Full body / cardio / mobilité / routine | 95 |
| Épaules | 69 |
| Dos | 68 |
| Pectoraux | 56 |
| Indice 3D / animation / anatomie / muscle activation | 56 |
| Jambes | 45 |
| Triceps | 30 |
| Abdos / gainage | 18 |
| Biceps | 17 |
| Aucun indice détecté | 150 |

Les 56 mentions de type 3D ne prouvent pas qu'une vidéo montre un personnage 3D cohérent ni qu'elle soit compatible avec le personnage maître Sport Energy. Toute analyse de mouvement/animation reste une étape distincte et non réalisée.

### 3.3 Créateurs et marques mentionnés dans les titres

Mentions les plus fréquentes (comptage par carte, chevauchements possibles) :

- DEMIC : 41 titres
- Fitonomy : 8 titres
- `@demicstory` : 6 titres
- `@sandroscpro` : 5 titres
- `@womenfitnessdrive` : 2 titres
- `@gainshub.official` : 2 titres
- GainsHub : 2 titres
- `@fitonomyapp` : 2 titres
- `@fitonomy.coach` : 2 titres
- `@fitlifeusa45` : 2 titres
- Lyfta : 1 titre
- Gym by Jordan : 1 titre
- `@TheFitnessWorkoutHub` : 1 titre
- `@worldwide.fitness24` : 1 titre

Ces mentions montrent une forte proportion de contenus tiers ou de marques, mais ne permettent pas d'identifier avec certitude le titulaire des droits. Un nom de créateur ou une origine « repost » ne vaut pas autorisation.

---

## 4. Vérification des droits — Pinterest

### 4.1 Preuves recherchées

Aucune des preuves acceptables suivantes n'a été trouvée pour un Pin :

- autorisation écrite explicite du titulaire des droits;
- licence claire couvrant téléchargement, hébergement cloud, traitement/transcodage, affichage/distribution et usage commercial éventuel;
- contenu original possédé par Sport Energy avec preuve de propriété;
- documentation vérifiable équivalente.

Ni l'enregistrement du Pin, ni l'URL Pinterest publique, ni l'URL d'une vidéo, ni le nom d'un créateur ne constituent une autorisation.

### 4.2 Statuts attribués

| Statut | Nombre | Motif |
|---|---:|---|
| `permission_required` | **279** | Carte présentant une durée affichée (candidat vidéo) et aucune autorisation documentée |
| `pending_verification` | **127** | Aucune durée affichée; nature vidéo/image non confirmée et aucune autorisation documentée |
| `authorized_for_download` | **0** | Aucune preuve |
| `authorized_for_hosting` | **0** | Aucune preuve |
| `authorized_for_reuse` | **0** | Aucune preuve |
| `rejected` | **0** | Aucun rejet formel effectué (aucune demande de droits engagée) |
| `metadata_only` | **0** en tant que statut principal | La conservation est en réalité `metadataOnly: true` pour les 406, avec `rightsStatus` `permission_required` ou `pending_verification` |

Tous les enregistrements portent en outre :

- `rightsHolder: "unknown"`;
- `authorizationEvidence: null`;
- `authorizedUses: []`;
- `authorizationDate: null`;
- `expirationDate: null`;
- `downloadStatus: "not_attempted"`;
- `importStatus: "not_imported"`;
- `validationStatus: "not_validated"`;
- `storageKey: null`.

### 4.3 Conséquence opérationnelle

- **Aucune vidéo Pinterest ne peut entrer dans le pipeline média cloud.**
- Seules les métadonnées autorisées (identifiant du Pin, URL originale, titre visible, durée affichée, référence de vignette, indices heuristiques) sont conservées dans `AUTHORIZED_MEDIA_CATALOG.json`.
- Si une autorisation est obtenue ultérieurement, elle devra être documentée (titulaire, preuve, usages autorisés, date, expiration éventuelle) avant tout téléchargement ou upload.

---

## 5. Contrôle des 120 clips wger déjà locaux

Ces clips ne proviennent pas de Pinterest; ils existent déjà dans `data/raw/videos` et sont référencés dans `data/processed/video_catalog.json`. Ils sont inclus dans le JSON sous `existingLocalAssetsPendingProductionClearance` pour ne pas les présenter comme autorisés en production.

| Indicateur | Valeur vérifiée |
|---|---:|
| Clips locaux | **120** |
| Octets cumulés | **1 082 624 067** |
| Durée cumulée | **1949,58 s** |
| Fichiers présents et probe OpenCV OK | **120 / 120** |
| Licence déclarée | **CC-BY-SA 4.0** |
| Auteur déclaré | **Goulart** |
| Source | **wger.de** |
| SHA-256 uniques | **119** |
| Doublon SHA-256 | **1 paire** : `475_244.mp4` et `477_243.mp4` (14 221 088 octets chacun) |
| Exercices couverts | **92** |
| Clips mappés catalogue | **117** |
| Clips non mappés | **3** : `802_210.mp4`, `803_234.mp4`, `1773_162.mp4` |
| Éligibles au pipeline production cloud | **0** |
| Stockés dans le cloud | **0** |

### 5.1 Statut de droits retenu pour wger

- `rightsStatus` : `authorized_for_download` (téléchargement local antérieur déjà effectué, licence CC-BY-SA 4.0 documentée dans le manifeste et les registres).
- `authorizedUses` : `["download_local_existing"]` uniquement.
- **Non éligible au pipeline de production cloud** (`productionPipelineEligible: false`) pour les motifs suivants :
  1. droits à l'image / de publicité des personnes filmées non documentés;
  2. conséquences ShareAlike de la génération de dérivés HLS à valider;
  3. absence d'avis juridique indépendant sur le registre de licences;
  4. la note du manifeste indique explicitement que la licence ne règle pas les droits de personnalité/publicité.
- Une revue juridique et une décision explicite sont nécessaires avant tout hébergement cloud, transcodage et diffusion production de ces 120 clips.

---

## 6. État de synchronisation MongoDB et du pipeline

| Élément | État |
|---|---|
| Écritures MongoDB effectuées par ce lot | **0** |
| Pins Pinterest synchronisés dans MongoDB | **0** |
| Médias cloud référencés dans `exercises` / `videos` | **0** |
| Objets cloud uploadés | **0** |
| Vidéos Pinterest téléchargées | **0** |
| Vidéos Pinterest validées | **0** |
| Vidéos associées à un exercice | **0** (aucune analyse visuelle) |
| Doublons Pinterest évités | Inventaire dédupliqué par ID : 406 uniques; 3 groupes de vignettes partagées signalés pour contrôle ultérieur |
| Doublon wger identifié | 1 paire SHA-256, non supprimée |
| Pipeline HLS / cache / upload | Non implémenté |

---

## 7. Travail restant (après approbation)

1. Décider si une campagne de demande d'autorisation auprès des créateurs/marques est lancée; documenter chaque réponse; ne rien télécharger avant preuve.
2. Éventuellement inspecter les Pins avec la session Pinterest autorisée, sans contournement ni téléchargement, pour confirmer la nature vidéo des 127 cartes sans durée et affiner les indices; cette étape n'a pas été faite dans ce lot.
3. Faire valider les droits à l'image des 120 clips wger et les obligations ShareAlike des dérivés HLS.
4. Définir les catégories officielles d'exercices et associer uniquement les médias autorisés.
5. Provisionner le stockage cloud choisi après approbation, créer le pipeline et les endpoints, puis synchroniser les métadonnées en mode contrôlé avec sauvegarde préalable.
6. Pour le personnage 3D : analyser séparément les mouvements des vidéos autorisées, créer les animations validées et ne jamais considérer un téléchargement comme une animation 3D.

---

## 8. Chemins exacts des fichiers

- Inventaire source : `C:/Users/kossa/AppData/Local/Temp/sport_energy_check/profile_cards_progress.json`
- Catalogue JSON : `docs/cloud-media/AUTHORIZED_MEDIA_CATALOG.json`
- Rapport LOT 1 : `docs/cloud-media/MEDIA_RIGHTS_VERIFICATION_REPORT.md`
- Rapport LOT 0 : `docs/cloud-media/LOT_0_PROJECT_AUDIT.md`
- Comparaison fournisseurs : `docs/cloud-media/CLOUD_STORAGE_PROVIDER_COMPARISON.md`
- Architecture proposée : `docs/cloud-media/CLOUD_MEDIA_ARCHITECTURE.md`
- Catalogue local wger : `data/processed/video_catalog.json`
- Manifeste wger : `data/manifests/wger_videos_downloaded.json`
- Vidéos locales : `data/raw/videos/` (aucune modification)

---

## 9. Conclusion

Sur les **406 Pins Pinterest** inventoriés, **0** dispose d'une autorisation vérifiée. Les **279** cartes avec durée sont des candidats vidéo nécessitant une autorisation (`permission_required`); les **127** autres restent `pending_verification`. Les **120 clips wger** locaux ont une licence CC-BY-SA 4.0 documentée mais ne sont pas encore éligibles à une mise en production cloud en raison des droits à l'image et des obligations ShareAlike. **Aucun média n'est autorisé pour le pipeline de production à ce stade.**
