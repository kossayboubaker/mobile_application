# Audit du compte Cloudflare pour Cloudflare R2 — Sport Energy

- Date de l'audit : 24/12/2026
- Mode : **lecture seule**, via la session navigateur Cloudflare déjà authentifiée dans Qoder IDE.
- Statut : **aucune ressource Cloudflare modifiée, créée ou supprimée ; aucun secret, cookie, token ou clé consulté ou affiché.**
- Références tarifaires officielles consultées le 24/12/2026 : `https://developers.cloudflare.com/r2/pricing/` et `https://developers.cloudflare.com/r2/get-started/`.

---

## 1. Accès à la session authentifiée

- Le tableau de bord Cloudflare (`https://dash.cloudflare.com/`) s'est ouvert avec la session déjà authentifiée.
- Aucun écran de connexion, CAPTCHA ou blocage de sécurité n'est apparu.
- Le compte affiché est le compte par défaut du tableau de bord. **L'adresse e-mail et l'identifiant de compte ne sont pas reproduits dans ce rapport.**
- Aucun mot de passe, cookie, jeton de session, clé API ou secret n'a été demandé, lu, copié ou journalisé.

## 2. Résultat de l'audit du compte

| Élément inspecté | Constat au 24/12/2026 |
|---|---|
| Compte accessible | **Oui** |
| R2 Object Storage disponible dans le menu | **Oui** (`Storage & databases > R2 Object Storage`) |
| R2 activé | **Non** — la page R2 ouvre l'écran « Get started with R2 for free » avec le bouton **`Activate R2`** |
| Abonnement R2 existant | **Non** — R2 n'apparaît pas dans les abonnements |
| Buckets R2 existants | **Aucun vérifiable** : sans abonnement R2 actif, R2 n'expose pas de liste de buckets ; aucun bucket n'est créé |
| Usage stockage / opérations R2 | **Aucun usage R2 visible** ; la page *Billable usage* n'affiche aucune donnée R2 |
| Plan Workers | **Workers Free actif** |
| Workers Paid | Non activé ; proposition distincte à 5 $/mois affichée |
| Moyen de paiement | **Aucun moyen de paiement enregistré** (`No payment method on file`, bouton `Add`) |
| Factures | **Aucune facture** (`Your account currently has no invoices.`) |
| Domaines / zones Cloudflare | **Aucun domaine** (`No data available` dans Domains / Overview) |
| Configuration Cloudflare pertinente pour Sport Energy | Compte sans domaine, sans R2, sans abonnement payant ; Workers Free actif uniquement |

### 2.1 Conséquence sur l'inspection de la configuration R2

R2 n'étant pas activé, les éléments suivants **ne peuvent pas exister ou être inspectés** à ce stade :

- buckets existants et noms de buckets ;
- réglages d'accès privé/public ;
- domaines personnalisés R2 ;
- règles de cycle de vie ;
- configurations CORS ;
- notifications d'événements ;
- clés ou jetons R2.

Aucun de ces éléments n'a été créé ou modifié.

## 3. Vérification tarifaire et palier gratuit

### 3.1 Ce que le tableau de bord affiche au 24/12/2026

La page d'activation R2 affiche les avantages du forfait :

- **10 Go/mois de stockage gratuits**, puis affichage de **0,015 $/Go-mois** pour les Go supplémentaires ;
- **1 million d'opérations Class A gratuites par mois**, puis **4,50 $/million** ;
- **10 millions d'opérations Class B gratuites par mois**, puis **0,36 $/million** ;
- **egress (sortie réseau) gratuit** ;
- offre disponible sur le stockage **Standard** uniquement.

### 3.2 Tarifs officiels vérifiés le 24/12/2026

| Poste | Tarif / règle officielle |
|---|---|
| Stockage Standard | **0,015 $/Go-mois** pour les abonnements existants ; passage à **0,0185 $/Go-mois** pour les nouveaux abonnements pay-as-you-go souscrits à partir du **1er janvier 2027**. Les abonnements existants avant cette date conservent 0,015 $/Go-mois jusqu'au **15 mars 2027**, puis passent à 0,0185 $/Go-mois. |
| Stockage Infrequent Access (IA) | **0,01 $/Go-mois**, durée minimale de facturation de 30 jours, récupération **0,01 $/Go** ; **pas de palier gratuit** pour l'IA. |
| Class A | **4,50 $/million** (Standard) ; **9,00 $/million** (IA). |
| Class B | **0,36 $/million** (Standard) ; **0,90 $/million** (IA). |
| Egress | **Gratuit** (hors services tiers connectés ou bande passante d'un autre fournisseur). |
| Palier gratuit mensuel | **10 Go-mois** de stockage Standard, **1 million** de Class A, **10 millions** de Class B, egress gratuit. |
| Buckets | **100 000 buckets inclus par compte** ; 0,10 $/bucket supplémentaire et par mois au-delà. |
| Bande passante par défaut | Jusqu'à **100 Gbps** en upload/download par compte (selon la documentation R2 consultée). |
| Arrondi de facturation | L'usage est arrondi à l'unité de facturation supérieure (par exemple 1,1 Go-mois peut être facturé 2 Go-mois). Des taxes peuvent s'ajouter. |

**Point d'attention tarifaire** : le prix affiché dans le tableau de bord aujourd'hui est 0,015 $/Go-mois. Le tarif 0,0185 $/Go-mois s'applique aux nouveaux abonnements pay-as-you-go à compter du 1er janvier 2027, avec une période transitoire pour les abonnements existants. Le tarif exact applicable doit être confirmé au moment du checkout R2.

### 3.3 Exigences de facturation et d'activation

- L'activation de R2 passe par un **checkout d'abonnement R2** dans le tableau de bord.
- Le compte n'a **aucun moyen de paiement enregistré** ; le checkout ne peut donc pas être finalisé en l'état.
- La documentation officielle indique qu'un abonnement R2 est nécessaire et que l'usage inclus est facturé mensuellement. Des sources communautaires Cloudflare indiquent qu'un moyen de paiement est demandé même pour utiliser le palier gratuit ; ce point devra être confirmé sur le checkout, sans le finaliser avant accord.
- Le forfait **Workers Paid à 5 $/mois** affiché est une offre distincte. La documentation R2 n'en fait pas un prérequis pour R2 ; l'activation R2 reste nécessaire.
- Aucun clic n'a été effectué sur `Activate R2` ni sur `Add` pour un moyen de paiement.

### 3.4 Le compte peut-il supporter un déploiement initial sans infrastructure payante ?

**En l'état, non : le compte ne peut pas activer R2 sans ajouter un moyen de paiement.** Sur le plan tarifaire, R2 ne demande pas d'abonnement mensuel fixe et le palier gratuit peut couvrir un petit déploiement initial :

- les sources wger locales représentent environ **1,08 Go** pour 120 clips ;
- des dérivés HLS 480p/720p et vignettes augmenteraient le stockage, mais un catalogue initial limité peut rester sous **10 Go-mois** si les dérivés sont maîtrisés ;
- l'egress est gratuit, ce qui limite le risque de coût lié au streaming ;
- le palier gratuit n'est **pas illimité** : au-delà de 10 Go-mois de stockage Standard, des Class A/Class B ou des seuils d'opérations, les dépassements sont facturés ;
- la facturation arrondit l'usage à l'unité supérieure.

Conclusion : **pas de coût R2 prévu dans le palier gratuit pour un démarrage sous les seuils, mais pas d'activation sans moyen de paiement et pas de garantie d'absence de dépassement.** Aucun média n'est par ailleurs autorisé pour la production à ce jour (voir `MEDIA_RIGHTS_VERIFICATION_REPORT.md`).

## 4. Architecture R2 recommandée pour Sport Energy

### 4.1 Bucket et arborescence

Bucket unique recommandé : **`sport-energy-media`**, privé par défaut.

```text
sport-energy-media/
  exercises/
    chest/
    back/
    shoulders/
    biceps/
    triceps/
    legs/
    glutes/
    abs/
    full_body/
  thumbnails/
    exercises/
  3d-assets/
    characters/
    anatomy/
    animations/
```

Exemple de clé d'objet pour un exercice :

```text
exercises/chest/{exercise_id}/{asset_id}/v{version}/master.m3u8
exercises/chest/{exercise_id}/{asset_id}/v{version}/480p/index.m3u8
exercises/chest/{exercise_id}/{asset_id}/v{version}/720p/index.m3u8
thumbnails/exercises/{exercise_id}/{asset_id}.webp
3d-assets/characters/{character_id}/v{version}/model.glb
3d-assets/anatomy/{structure_id}/v{version}/...
3d-assets/animations/{exercise_id}/{animation_id}/v{version}/...
```

- Séparer les sources, dérivés HLS et vignettes par sous-dossiers ou suffixes de version pour permettre l'invalidation du cache Flutter.
- Conserver une version (`v{version}`) pour ne jamais écraser un média servi aux clients.
- Ne placer dans ce bucket que des médias ayant le statut de droits `authorized_for_reuse` et une validation de production. **Aujourd'hui : 0 média autorisé.**

### 4.2 Sécurité du bucket

- **Bucket strictement privé** : pas d'accès public direct, pas de domaine `r2.dev` public, pas de domaine personnalisé public au démarrage.
- Accès applicatif uniquement via le backend FastAPI et des **URLs présignées de courte durée** (par exemple 5 à 15 minutes, TTL configurable).
- CORS restrictif, à ajouter seulement si nécessaire pour le client ; ne pas ouvrir `*` sur le bucket.
- Activer les règles de cycle de vie utiles après création : par exemple abandon des uploads multipart incomplets au bout de quelques jours, et éventuellement transition vers Infrequent Access pour les sources froides après revue des coûts de récupération.
- Notifications d'événements : non nécessaires au démarrage ; ne pas en configurer sans besoin.
- Journaliser les accès applicatifs sans jamais écrire de clé, de secret ou d'URL présignée complète dans les logs.

### 4.3 Intégration FastAPI S3-compatible

- Utiliser `boto3` avec l'endpoint S3 de R2 : `https://<ACCOUNT_ID>.r2.cloudflarestorage.com` (l'identifiant de compte réel n'est pas reproduit ici), la région S3 `auto` et la signature AWS SigV4.
- Créer un **jeton API R2 dédié** avec des droits limités au bucket `sport-energy-media` (lecture/écriture des objets nécessaires au pipeline, pas-un accès global au compte).
- Stocker les identifiants uniquement dans les variables d'environnement du backend, par exemple :
  - `MEDIA_S3_ENDPOINT_URL`
  - `MEDIA_S3_REGION`
  - `MEDIA_S3_BUCKET`
  - `MEDIA_S3_ACCESS_KEY_ID`
  - `MEDIA_S3_SECRET_ACCESS_KEY`
  - `MEDIA_SIGNED_URL_TTL_SECONDS`
- Ne jamais versionner ces valeurs, ne jamais les inclure dans une réponse API ou dans l'APK Flutter.
- Faire transiter les uploads par le backend ou un pipeline d'administration contrôlé ; valider type MIME, taille et checksum avant stockage.
- Exposer à Flutter uniquement des métadonnées et des URLs présignées/HLS à durée courte. **Flutter ne doit jamais recevoir de clé Cloudflare, de jeton R2 ni d'identifiant de compte.**

### 4.4 Droits et prérequis avant tout upload

Le bucket ne doit recevoir aucun média tant que les droits ne sont pas validés :

- 406 Pins Pinterest inventoriés : **0 autorisé** ; 279 `permission_required`, 127 `pending_verification` ;
- 120 clips wger locaux : licence CC-BY-SA 4.0 déclarée, mais **non éligibles à la production cloud** en raison des droits à l'image et des obligations ShareAlike à valider ;
- aucun objet cloud, aucune synchronisation MongoDB et aucun upload n'a été effectué.

## 5. Actions réalisées et actions non réalisées

**Réalisé (lecture seule) :**

- ouverture du tableau de bord avec la session authentifiée existante ;
- inspection des pages Compte/Accueil, R2, Abonnements, Usage facturable, Factures et Domaines ;
- consultation des pages officielles de tarification et de démarrage R2 ;
- rédaction du présent rapport.

**Non réalisé volontairement :**

- aucun clic sur `Activate R2` ;
- aucun ajout de moyen de paiement ;
- aucune création de bucket, de jeton API, de clé ou de domaine ;
- aucune modification de configuration existante ;
- aucune lecture de cookies, jetons, clés ou secrets ;
- aucun upload de média, aucune écriture MongoDB, aucune modification Flutter/FastAPI.

## 6. Prochaines étapes proposées (après accord explicite)

1. Valider l'ajout d'un moyen de paiement et l'activation de l'abonnement R2, puis vérifier le tarif affiché au checkout (0,015 $ ou 0,0185 $/Go-mois selon la date).
2. Créer le bucket privé `sport-energy-media` et les préfixes convenus.
3. Créer un jeton API R2 limité à ce bucket et le placer uniquement dans les variables d'environnement FastAPI.
4. Configurer les règles de cycle de vie et, si nécessaire seulement, CORS restreint.
5. Mettre en place le pipeline d'upload/transcodage HLS et les endpoints FastAPI d'URLs présignées.
6. N'uploader que des médias ayant une preuve de droits `authorized_for_reuse` et une validation de production.

## 7. Sources

- [Cloudflare R2 — Pricing](https://developers.cloudflare.com/r2/pricing/) (consultée le 24/12/2026)
- [Cloudflare R2 — Get started](https://developers.cloudflare.com/r2/get-started/) (consultée le 24/12/2026)
- [Cloudflare R2 — Documentation](https://developers.cloudflare.com/r2/) (consultée le 24/12/2026)
- [Cloudflare Community — R2 free tier: is a payment method required on the Free plan?](https://community.cloudflare.com/t/r2-free-tier-is-a-payment-method-required-on-the-free-plan/987997) (source communautaire indicative, à confirmer au checkout)
