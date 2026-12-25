# LOT 0 — Audit source Pinterest et état d'implémentation courant

- Date : **24/12/2026**
- Périmètre : migration progressive des vidéos d'exercices Pinterest vers Backblaze B2 pour Sport Energy.
- Mode : **lecture seule**. Aucun accès réseau à Pinterest, aucune nouvelle collecte du profil, aucun téléchargement, aucun upload, aucune écriture MongoDB, aucune création de bucket ou de clé, aucune modification du code applicatif.
- Inventaire source réutilisé : `C:/Users/kossa/AppData/Local/Temp/sport_energy_check/profile_cards_progress.json` (406 Pins, sauvegarde du `2026-12-24T17:17:36.751Z`).
- Livrable machine : `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` (406 enregistrements normalisés).
- Statut : **LOT 0 terminé — en attente d'approbation avant LOT 2/3 et implémentation.**

---

## 1. Synthèse

- L'inventaire sauvegardé contient **406 Pins uniques**, avec **406 identifiants** et **406 URLs Pinterest** uniques.
- **279 Pins** affichent une durée (candidats vidéo) ; **127 Pins** n'affichent pas de durée et restent de nature média non confirmée.
- Les métadonnées disponibles sont **partielles** : l'inventaire ne contient pas de champs structurés séparés pour le titre, la description, le créateur, l'URL source originale, le type média, l'URL de téléchargement, la catégorie d'exercice ou le statut de droits.
- Les indices de créateur, de thème/catégorie et de style sont **heuristiques** et ne constituent pas une vérification de contenu ni une preuve de droits.
- **Aucune vidéo Pinterest n'est téléchargée, importée ou autorisée.** Tous les enregistrements restent en conservation `metadata_only`.
- **Backblaze B2 est désormais activé** en palier gratuit, sans moyen de paiement, sans bucket créé et sans clé applicative restreinte générée par l'agent. Le compte n'est pas encore prêt pour un upload média.
- L'application ne contient actuellement **aucun pipeline de migration B2**, aucun endpoint média signé, aucun SDK S3/B2, aucun dashboard de migration et aucun schéma de droits/média cloud dans MongoDB.

---

## 2. Inventaire Pinterest réutilisé

### 2.1 Source et intégrité

| Indicateur | Valeur vérifiée |
|---|---:|
| Enregistrements dans la sauvegarde | **406** |
| Identifiants Pin uniques | **406** |
| URLs Pinterest uniques (`https://www.pinterest.com/pin/<id>/`) | **406** |
| Cartes avec `aria` non vide | **406** |
| Cartes avec `durationLabel` non vide | **279** |
| Cartes sans durée affichée | **127** |
| Cartes avec vignette (`img`) | **403** |
| Cartes sans vignette | **3** |
| URLs de vignette uniques | **399** |
| Groupes de signatures de vignette partagées | **3** (`f439…` ×3, `9ada…` ×2, `1875…` ×2) |
| Titre nettoyé « Sans titre » | **94** |
| Titre nettoyé « Instagram » | **9** |
| Titre nettoyé « DEMIC » | **4** |
| Titres visibles uniques après nettoyage du préfixe d'interface | **273** |

La sauvegarde est limitée aux **406 Pins du flux sauvegardé**. Aucune recollecte du profil complet n'a été faite ; des Pins non présents dans cette sauvegarde ne sont pas inventés ni ajoutés.

### 2.2 Champs présents dans la sauvegarde brute

Champs effectivement présents sur les 406 cartes : `id`, `href`, `aria`, `durationLabel`, `text`, `img`, `srcset`, `sig`, `top`.

Champs absents de la sauvegarde : titre structuré, description structurée, créateur vérifié, URL source originale vérifiée, type média explicite, URL de téléchargement, catégorie d'exercice normalisée, statut de droits.

### 2.3 Couverture des informations demandées

| Information demandée | Couverture réelle dans l'inventaire existant | Traitement LOT 0/LOT 1 |
|---|---|---|
| Pin ID | **406 / 406** | `pinId` |
| URL Pinterest | **406 / 406** | `pinterestUrl` construite depuis l'ID |
| Titre | **406 / 406** texte visible nettoyé de `aria` | `title` ; le texte visible peut mélanger titre et description |
| Description | **0 / 406** champ séparé | `description: null`, statut explicite ; non inventée |
| Créateur original | **0 / 406** vérifié ; **56 / 406** mentions heuristiques dans le texte | `originalCreatorCandidatesHeuristicOnly`, non vérifié |
| URL source originale | **0 / 406** vérifiée ; **4 / 406** URLs mentionnées dans le texte visible | `originalSourceUrlMentionsInVisibleText`, non vérifiée |
| Type média | **279 / 406** vidéo avec durée affichée ; **127 / 406** inconnu | `mediaType` = `video` ou `unknown` |
| Durée vidéo | **279 / 406** | `videoDurationLabel` et `videoDurationSeconds` |
| Vignette | **403 / 406** | `thumbnailUrl` ; 3 absentes |
| Catégorie d'exercice | **255 / 406** au moins une catégorie heuristique mappée ; **151** non classées | `exerciseCategory`, purement heuristique |
| Disponibilité de téléchargement | **0 / 406** confirmée | `downloadAvailability: unknown_not_assessed_no_authorization` |
| Statut de vérification des droits | **406 / 406** classés | `permission_required` (279), `pending_verification` (127) |

### 2.4 Durées et catégories heuristiques

- Durée affichée : minimum **4 s**, maximum **99 s**, médiane **30 s**.
- Répartition : ≤ 15 s : **26** ; 16–30 s : **121** ; 31–60 s : **122** ; > 60 s : **10**.
- Catégories heuristiques (multi-étiquettes, chevauchements possibles, non vérifiées visuellement) :
  - `full_body` : 95
  - `shoulders` : 69
  - `back` : 68
  - `chest` : 56
  - `arms` : 46
  - `legs` : 45
  - `core` : 18
  - `unclassified` : 151
  - indice de style 3D/animation/anatomie : 56 cartes (indice séparé, pas une catégorie d'exercice)
- **150 cartes** n'ont aucun indice thématique textuel dans le catalogue existant ; **151** sont sans catégorie bucket mappée après séparation des indices de style.

---

## 3. État actuel de l'implémentation projet

### 3.1 Backend FastAPI

- Aucun paramètre de configuration B2/S3, bucket, endpoint ou clé de signature média n'existe dans `backend/app/config.py`.
- `backend/requirements.txt` ne contient pas `boto3` ni SDK de stockage objet.
- Aucun routeur média cloud, aucune génération d'URL présignée, aucun pipeline d'upload/validation/transcodage HLS.
- Les routes catalogue publiques existantes (`/api/exercises`, `/api/videos`, etc.) ne doivent pas être cassées ; les futurs endpoints média devront être additifs et authentifiés côté administration.
- Le fallback Express reste en place ; `/media/videos` expose aujourd'hui les vidéos locales statiquement. Aucun changement n'a été effectué.

### 3.2 Modèle de données MongoDB

- Collections existantes pertinentes : `exercises`, `videos`, `feature_content`.
- Aucun champ cloud structuré (`storageProvider`, `storageKey`, `hlsMasterKey`, `rightsStatus`, `authorizationEvidence`, etc.) n'est présent dans les documents actuels.
- Aucune collection de migration, de droits média ou de journal d'upload n'existe.
- Aucune écriture, aucun index et aucune migration n'ont été effectués pendant ce LOT 0.

### 3.3 Interface d'administration

- Les pages d'administration Flutter existantes couvrent utilisateurs, rôles, audit, réglages, équipes, programmes et état backend.
- **Aucun dashboard de migration média** n'existe : ni compteur de Pins, ni statut d'autorisation, ni contrôle d'upload individuel/lot, ni estimation de stockage/quota.

### 3.4 Backblaze B2

- B2 Cloud Storage est activé depuis le 24/12/2026 (voir `docs/cloud-media/BACKBLAZE_FINAL_ACCOUNT_READINESS.md`).
- État vérifié : **aucun bucket**, **aucun upload**, **aucun moyen de paiement ajouté**, **aucune clé applicative restreinte créée par l'agent**.
- Une Master Application Key par défaut est visible après activation ; son secret n'a pas été lu et elle ne doit pas être utilisée dans Flutter ou le pipeline.
- Les plafonds Caps & Alerts n'ont pas été modifiés dans cette étape et devront être revus avant tout upload.

---

## 4. Écarts à combler avant implémentation

| Domaine | Écart constaté | Conséquence |
|---|---|---|
| Autorisations Pinterest | 0 média autorisé ; métadonnées incomplètes | Aucun téléchargement/upload possible aujourd'hui |
| Champs créateur/source/description | Non disponibles de façon structurée dans la sauvegarde | Ne pas inventer ; enrichissement futur contrôlé uniquement si nécessaire |
| Catégories d'exercice | Heuristiques et incomplètes (151 non classées) | Revue humaine nécessaire avant tout mapping bucket |
| Backend média | Aucun SDK B2, aucune URL signée, aucun pipeline | LOT 2/3 et implémentation à faire après approbation |
| Stockage B2 | Bucket privé et clé restreinte non créés | À créer uniquement après approbation explicite |
| Dashboard | Aucun écran de migration ni de suivi | À concevoir et implémenter après validation |
| MongoDB | Aucun schéma média/rights/journal | Conception additive et sauvegarde préalable requises |
| Sécurité | Express expose encore les vidéos locales statiquement | Conserver le fallback sans régression ; sécuriser la cible cloud |

---

## 5. Actions réalisées et non réalisées

**Réalisé :**

- audit de la sauvegarde Pinterest existante (406 cartes) ;
- création de `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` avec les champs disponibles et les statuts explicites ;
- revue de l'état du backend, de MongoDB et de l'administration par rapport à la migration ;
- vérification de l'état B2 après activation ;
- rédaction du présent rapport LOT 0.

**Non réalisé volontairement :**

- aucune nouvelle collecte du profil Pinterest ;
- aucun accès aux Pins individuels, aucun contournement d'authentification, de DRM ou de protection ;
- aucun téléchargement de vidéo ou de vignette ;
- aucune création de bucket, clé applicative, objet ou ressource cloud ;
- aucun upload ;
- aucune écriture MongoDB ;
- aucune modification du code Flutter, FastAPI, Express, des fichiers locaux ou de la collection Pinterest.

---

## 6. Prochaine étape

Attendre l'approbation de l'utilisateur avant de passer au LOT 2 (architecture B2) et au LOT 3 (plan d'implémentation). Aucune migration automatique et aucun upload ne doivent être lancés sans autorisation documentée des médias et approbation explicite.
