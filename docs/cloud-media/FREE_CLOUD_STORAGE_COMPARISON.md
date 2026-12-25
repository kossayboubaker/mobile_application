# Comparaison des fournisseurs de stockage cloud réellement gratuits — Sport Energy

- Date de vérification des sources officielles : **24/12/2026**
- Budget cible : **0 $**
- Statut : **audit documentaire et recommandation uniquement**. Aucun compte, bucket, clé, paiement, ressource cloud ni upload n'a été créé. Aucune modification de l'application, de MongoDB ou du compte Cloudflare n'a été effectuée.
- Règle de sélection : un fournisseur qui exige une carte bancaire pour activer son offre est classé séparément et **n'est pas retenu comme solution préférée**, même s'il possède un palier gratuit.
- Rappel droits média : **0 média n'est autorisé pour l'hébergement ou la diffusion en production à ce stade** (406 Pins Pinterest en métadonnées uniquement, 120 clips wger locaux non éligibles au cloud tant que les droits à l'image et les obligations ShareAlike des dérivés ne sont pas validés — voir `MEDIA_RIGHTS_VERIFICATION_REPORT.md`). Aucun upload ne doit être réalisé avant autorisation de droits.

---

## 1. Synthèse comparative

| Provider | Free storage | Bandwidth | Credit card required | Private storage | Signed URLs | Automatic billing risk |
|---|---|---|---|---|---|---|
| **Backblaze B2** | 10 Go permanents (puis 6,95 $/To-mois) | Egress gratuit jusqu'à 3× le stockage moyen mensuel (6/15/30 Go/mois pour 2/5/10 Go moyens), puis 0,01 $/Go ; requêtes de lecture, HTTP Range et segments HLS **Class B gratuites** | **Non** — « No credit card required » sur l'inscription officielle | Oui — buckets `allPrivate` | Oui — `b2_get_download_authorization` (1 s à 604 800 s) et URLs présignées S3 via `boto3` | **À encadrer** : Class A/B/C gratuites en pay-as-you-go ; Class D réservée aux Event Notifications (2 500/jour gratuites, non plafonnable). Sans carte, des plafonds quotidiens renvoient 403 sur certaines opérations, mais la documentation **ne garantit pas un coût 0 $ en toutes circonstances** (charges illimitées sans plafonds ; facturation d'un compte sans carte non explicitement spécifiée). **Facturé si une carte est ajoutée ou si un plafond manque.** |
| **Supabase Storage Free** | 1 Go / projet (500 Mo de base incluse séparément) | 5 Go/mois + 5 Go de « cached egress » | Non requis pour le plan Free ; pas de phrase officielle explicite « aucune carte » trouvée | Oui — buckets privés par défaut + RLS | Oui — signed URLs à durée limitée ; protocole S3 | **Faible sur le plan Free** : pas de facturation automatique de dépassement documentée ; restrictions Fair Use / pause / lecture seule / HTTP 402. Facturation uniquement si passage volontaire à un plan payant |
| **ImageKit — Forever Free** | 3 Go fixes de DAM | 20 Go/mois ; 0 domaine personnalisé / 0 lien public inclus | Inscription sans champ carte visible ; à confirmer avant validation du compte (aucun compte créé ici) | Oui — fichiers privés + restriction des URLs non signées | Oui — URLs signées avec expiration (`ik-s`, `ik-t`), disponibles sur tous les plans dont le Free | **Faible sur le plan Free** : à dépassement mensuel, la fonctionnalité concernée **s'arrête** jusqu'au mois suivant ou au passage payant. Overage autorisé uniquement à partir du plan Lite payant (9 $/mois) |
| **Cloudinary — Free** | 25 crédits/mois mutualisés (1 crédit = 1 Go stockage managé **ou** 1 Go bande passante **ou** 1 000 transformations **ou** 500 s vidéo SD **ou** 250 s vidéo HD) | Inclus dans les 25 crédits ; la bande passante vidéo dédiée (2 Go+) est une option de plans payants | **Non** — « No credit card required » affiché sur la page tarifaire | Oui — mode `private` / `authenticated`, mais les dérivés sont publics sauf transformations strictes ; contrôle d'accès avancé payant | Oui — URLs signées et `private_download_url` limitée dans le temps (mais non cachée CDN et double consommation de bande passante) | **Faible sans carte mais imprévisible** : limites « soft » avec relance commerciale à l'upgrade ; pas de débit automatique sans carte, mais comportement au-delà des quotas non garanti comme arrêt net |
| **Cloudflare R2** | 10 Go-mois Standard, 1 M Class A, 10 M Class B | Egress gratuit | **Oui en pratique sur le compte audité** : l'activation R2 passe par un checkout d'abonnement et aucun moyen de paiement n'est enregistré (`CLOUDFLARE_R2_ACCOUNT_AUDIT.md`) | Oui | Oui (S3 présigné) | **Élevé** dès l'activation : moyen de paiement requis, puis dépassements facturés (stockage 0,015 $/Go-mois ou 0,0185 $ selon la date, Class A/B) |
| **Oracle Cloud Always Free** | 20 Go combinés Object Storage (Standard/Infrequent/Archive) | 10 To/mois sortants | **Oui** — carte de crédit ou de débit demandée pour la création/vérification d'identité | Oui | Oui (S3 compatible / pre-authenticated requests) | **Moyen à élevé** : carte enregistrée ; risque de ressources payantes ou d'erreurs de configuration facturées ; hors solution sans carte |
| **Firebase Storage** | Plans Spark : **aucun Cloud Storage**. Quotas sans coût uniquement sur Blaze (ex. 5 Go, 100 Go/mois download selon type de bucket) | Quotas inclus sur Blaze, puis tarification Google Cloud | **Oui** — passage Blaze / compte de facturation obligatoire | Oui (règles de sécurité) | Indirect — URLs de téléchargement à jeton de longue durée ; URLs signées GCS possibles avec compte de service | **Élevé** : dépassement du palier sans coût facturé **automatiquement** au compte de facturation |
| **Hugging Face Hub** | 100 Go privés gratuits (public : best-effort) ; PRO 9 $/mois pour 1 To privé + pay-as-you-go | Non conçu comme CDN vidéo applicatif ; pas de quota egress streaming grand public documenté ici | Non pour le palier gratuit | Oui (accès par compte/token) | **Non** — pas d'URLs signées de lecture courtes natives comparables à un stockage objet | Faible sur le gratuit, mais **inadapté** comme backend média/CDN ; PRO payant et pay-as-you-go si activé |
| **GitHub Releases / dépôts** | Dépôt recommandé < 1 Go, fortement < 5 Go ; fichiers Git > 50 Mo avertis, > 100 Mo bloqués ; assets de Release pour gros binaires | Pas de quota de bande passante public annoncé pour Releases, mais usage CDN soumis à l'AUP | Non | **Non** pour une diffusion applicative privée signée | **Non** | **Aucun risque de facturation**, mais **risque de suspension/violation AUP** (interdiction d'utiliser GitHub comme CDN ou hébergement excessif) |
| **Storj** | **Essai 30 jours uniquement** — pas de palier gratuit permanent | Inclus dans l'essai puis facturé (7 $/To stockage et egress) | Oui pour continuer après l'essai | Oui | Oui (S3 présigné) | **Élevé** — l'essai n'est pas une gratuité permanente ; risque de conversion payante (5 $/mois minimum) |
| **AWS S3 (+ CloudFront)** | Pas de palier permanent vérifié ici ; stockage selon région/classe | Exemple officiel S3 Europe (Irlande) : **0,09 $/Go** sortant ; CloudFront facturé séparément | Oui | Oui | Oui (URLs présignées) | **Élevé** — egress coûteux pour la vidéo mobile, facturation à l'usage |
| **MinIO (auto-hébergé)** | Logiciel open source gratuit, mais pas un service cloud | Bande passante du serveur à la charge de l'exploitant | Non | Oui (à configurer) | Oui (S3 présigné) | Pas de facture fournisseur, mais **coût matériel, électricité, exploitation, sauvegardes** ; pas adapté à une production mobile sans équipe infra |

Légende « Credit card required » : **Oui** = carte exigée pour créer/activer le service concerné ; **Non** = aucune carte demandée à l'inscription ; **à confirmer** = à vérifier au checkout sans jamais finaliser un paiement.

---

## 2. Analyse détaillée par fournisseur

### 2.1 Backblaze B2 — candidat principal (sans carte, palier permanent)

**Nature de l'offre** : palier gratuit permanent (pas un essai), sans carte bancaire à l'inscription officielle (« No credit card required »).

**Chiffres et règles vérifiés le 24/12/2026 :**

- **Stockage** : 10 Go gratuits en permanence ; au-delà, **6,95 $/To-mois** (environ 0,00695 $/Go-mois), facturation à l'octet-heure, sans frais de taille minimale ni de durée minimale de conservation.
- **Egress** : gratuit jusqu'à **3× la moyenne mensuelle de stockage**. Avec 10 Go stockés en permanence, cela représente environ **30 Go/mois** de sortie gratuite. Au-delà : **0,01 $/Go**. Des accords de sortie gratuite existent via certains partenaires CDN/compute (à ne pas activer sans accord explicite).
- **API** : **Class A** (écritures/upload : `PutObject`, `UploadPart`, `CreateMultipartUpload`, `DeleteObject`…), **Class B** (téléchargements : `GetObject`, `HeadObject`, requêtes HTTP Range et GET de segments/playlists HLS) et **Class C** (listings/gestion : `ListObjectsV2`, `HeadBucket`, `CopyObject`…) sont **gratuites** pour les clients pay-as-you-go. **Class D** ne concerne que les **Event Notifications** (appels sortants) : 2 500/jour gratuites puis 0,004 $/10 000 ; elle ne couvre **aucun téléchargement, aucune requête `GetObject`/Range et aucun segment HLS**. Les plafonds quotidiens (**Caps & Alerts**) couvrent le stockage et les transactions Class A/B/C (la documentation API mentionne aussi `403 download_cap_exceeded` pour les téléchargements) ; **ils ne peuvent pas être définis pour Class D**. Comptes non payants : `403 transaction_cap_exceeded`, `403 download_cap_exceeded` ou erreur de plafond de stockage. Sans plafond configuré, les charges peuvent être illimitées.
- **Buckets** : 100 buckets par compte ; buckets `allPrivate` par défaut recommandés — chaque téléchargement exige un jeton d'autorisation.
- **URLs privées** : `b2_get_download_authorization` génère un jeton limité à un préfixe avec une durée de validité de **1 seconde à 604 800 secondes (7 jours)** ; également compatible S3 avec `boto3` et URLs présignées.
- **Limites futures signalées** : limite de 25 milliards de fichiers par bucket à partir de février 2027 et 100 buckets par compte (sans impact sur un catalogue d'exercices).

**Limites techniques** : pas de transcodage/HLS natif ni de CDN intégré ; pas de transformations d'images ; la lecture HLS nécessiterait de produire segments et playlists puis de signer chaque playlist/segment ou d'utiliser un proxy FastAPI. Les GET de segments HLS sont des opérations **Class B gratuites** (aucun coût Class D par segment) ; l'impact éventuel porte sur le stockage et l'egress (octets), pas sur les transactions de lecture.

**Usage commercial** : autorisé par le service de stockage objet payant/gratuit ; aucun verrouillage type « usage démo uniquement » identifié. Les médias doivent respecter leurs propres droits (non couverts par B2).

**Avantages** : seule offre vérifiée combinant **stockage objet privé durable, 10 Go permanents, egress généreux, API S3, URLs signées, aucune carte à l'inscription**. Des plafonds quotidiens peuvent bloquer certaines opérations en 403, mais la documentation officielle **ne garantit pas un coût 0 $ en toutes circonstances** : sans plafonds, des charges illimitées peuvent s'accumuler ; Class D ne peut pas être plafonnée ; le comportement de facturation d'un compte sans carte n'est pas explicitement spécifié. Les plafonds et le comportement réel doivent être vérifiés dans la console avant tout upload, sans ajouter de carte.

**Points d'attention** : 10 Go est proche du volume actuel des seules sources locales wger (~1,08 Go) ; avec des dérivés 480p/720p et vignettes, il faut budgéter le stockage. L'egress gratuit dépend du stockage moyen : stocker moins de 10 Go réduit le quota gratuit proportionnellement (3×). Le prix et les plafonds doivent être revérifiés au moment de la création.

**Adéquation Sport Energy** : **la meilleure pour un stockage objet principal à coût 0 $ sans carte**, à condition d'accepter un streaming progressif MP4 + Range d'abord et une politique de quotas stricte côté FastAPI.

---

### 2.2 Supabase Storage Free — repli pour très petit catalogue

**Nature de l'offre** : plan Free permanent (projets gratuits), sans abonnement payant obligatoire ; pas de mention officielle explicite « aucune carte requise » trouvée, mais le plan Free est conçu sans moyen de paiement.

**Chiffres vérifiés :**

- **1 Go de stockage** par projet, **5 Go d'egress/mois + 5 Go de cached egress**.
- **Taille maximale d'un fichier uploadé** via Storage : **50 Mo**.
- API requêtes illimitées, 50 000 MAU, 500 Mo de base par projet, 2 projets actifs gratuits.
- **Projets en pause après 7 jours de faible activité** ; restauration possible dans l'année (données et configuration conservées).

**Sécurité** : buckets privés par défaut, politiques RLS, **signed URLs**, protocole S3. Bonne intégration avec un backend Python.

**Facturation** : sur le plan Free, les dépassements déclenchent notifications et restrictions Fair Use (pause, lecture seule, HTTP 402, listing/suppression encore possibles pour libérer de l'espace) ; **aucune facturation automatique de dépassement n'est documentée sur le plan Free**. Les tarifs d'overage s'appliquent seulement après passage volontaire à un plan payant.

**Limites** : 1 Go ne couvre pas les 1,08 Go de sources wger actuelles ni des variantes HLS ; fichier limité à 50 Mo (suffisant pour des clips courts mais bloque les masters plus longs) ; pause pour inactivité pénalisante pour une app peu utilisée ; quotas plus serrés que B2.

**Usage commercial** : autorisé sur le plan Free (sous réserve des conditions générales Supabase).

**Adéquation** : **repli pour un mini-catalogue de vignettes ou quelques clips très courts (< 1 Go au total, < 50 Mo/fichier)**, pas pour la bibliothèque complète ni pour un stockage principal durable.

---

### 2.3 ImageKit — Forever Free (alternative ciblée)

**Nature de l'offre** : plan **Forever Free à 0 $/mois**, sans limite de durée, limites mensuelles remises à zéro le 1er de chaque mois.

**Chiffres vérifiés :**

- **20 Go de bande passante/mois**.
- **3 Go de stockage DAM fixes**.
- **500 unités de traitement vidéo (VPU)/mois** et **650 unités d'extension/mois**.
- 2 utilisateurs, 500 purges de cache/mois, **0 domaine personnalisé / 0 lien public**.
- Upload : image 25 Mo max, vidéo **100 Mo max**, brut 25 Mo max.
- Optimisation, transformations et streaming disponibles sur tous les plans dans la limite des quotas.

**Comportement au dépassement (doc officielle « How pricing works »)** : « If you exceed the free plan inclusions in the middle of a month, the corresponding functionality will stop. You must upgrade to a paid plan to resume using the feature. » Les limites du plan Free sont donc des **arrêts de fonctionnalité**, pas une facturation. Le plan Lite payant (9 $/mois) ajoute explicitement l'overage autorisé pour bande passante et stockage.

**Sécurité** : URLs signées avec expiration (`ik-s`, `ik-t`) et fichiers privés disponibles **sur tous les plans, y compris le Free** ; restriction possible des URLs non signées et des transformations non nommées. Le WAF avancé (IP/géo/referrer) est réservé aux offres entreprise.

**Points d'attention** : 3 Go est plus petit que B2 et le stockage est « fixe » ; la limite de 100 Mo par vidéo et l'absence de domaine personnalisé/liens publics limitent l'usage ; les VPU facturent le traitement vidéo à la durée × résolution × codec (480p/720p HLS peut consommer vite). L'inscription affiche email/nom/mot de passe sans carte, mais **la politique exacte de carte au moment de la validation du compte doit être confirmée avant inscription** (aucun compte créé ici).

**Usage commercial** : plan Free utilisable pour une application ; restrictions liées aux quotas et fonctionnalités, pas une interdiction commerciale générale identifiée.

**Adéquation** : **alternative pour un petit catalogue (< 3 Go, clips < 100 Mo)** ou pour des transformations/vignettes, pas comme bibliothèque complète si l'egress ou les VPU augmentent.

---

### 2.4 Cloudinary — Free (vignettes et petits médias uniquement)

**Nature de l'offre** : **$0 Free forever**, « No credit card required » sur la page tarifaire, 3 utilisateurs.

**Chiffres vérifiés :**

- **25 crédits/mois** mutualisés : 1 crédit = 1 000 transformations **ou** 1 Go de stockage managé **ou** 1 Go de bande passante de visualisation **ou** 500 s de traitement vidéo SD **ou** 250 s de traitement vidéo HD.
- Vidéo : uploads, transformations et livraison vidéo consomment des crédits ; chaque transformation vidéo unique est comptée une fois.
- **2 Go de bande passante vidéo** est présenté comme réservé aux plans payants / boosté 2:1 pour la diffusion vidéo ; la livraison vidéo sur le plan Free reste très limitée.
- Les limites du Free sont des **limites souples** : la FAQ indique qu'après dépassement Cloudinary contacte l'utilisateur pour proposer une montée de plan. Sans carte, aucun prélèvement automatique n'est possible, mais le comportement exact (dégradation, blocage ou continuation tolérée) est **opaque**.
- **Sécurité** : `private` / `authenticated`, URLs signées, `private_download_url` à durée limitée (1 h par défaut, configurable) mais **non cachée par le CDN et consommant deux fois la bande passante** ; les dérivés peuvent être publics sans transformations strictes ; le contrôle par token/cookie est réservé aux plans avancés.

**Usage commercial** : plan Free utilisable « as long as you want » selon la FAQ, avec limites de crédits.

**Adéquation** : **non recommandé comme stockage principal** (25 crédits = environ 25 Go de stockage **ou** 25 Go de bande passante, pas les deux ; vidéo coûteuse en crédits et en traitement). Éventuellement utile pour des vignettes/transformations d'images en très petit volume, pas pour diffuser les 120 clips wger ni des variantes HLS.

---

### 2.5 Cloudflare R2 — exclu par décision utilisateur

- Offre techniquement solide : 10 Go-mois Standard, 1 M Class A, 10 M Class B, egress gratuit, API S3, buckets privés, URLs présignées.
- **Mais l'audit réel du compte** (`CLOUDFLARE_R2_ACCOUNT_AUDIT.md`) montre : R2 non activé, aucun bucket, aucun moyen de paiement enregistré, Workers Free actif ; l'activation ouvre un checkout d'abonnement et l'ajout d'un moyen de paiement est nécessaire.
- Décision explicite : **ne pas utiliser Cloudflare R2 si l'activation exige une carte ; ne pas demander à l'utilisateur d'ajouter une carte pour accéder à un quota gratuit.**
- Risque de facturation en cas d'activation : stockage au-delà de 10 Go, opérations Class A/B au-delà des inclus, et changement tarifaire annoncé (0,0185 $/Go-mois pour les nouveaux abonnements pay-as-you-go à partir du 1er janvier 2027).

**Adéquation** : **écarté** dans le cadre actuel. À reconsidérer uniquement si l'utilisateur accepte explicitement un moyen de paiement plus tard.

---

### 2.6 Oracle Cloud Always Free — exclu (carte requise)

- 20 Go combinés Object Storage Standard/Infrequent/Archive, 50 000 requêtes API/mois, 10 To/mois sortants, ressources « Always Free » pour la durée de vie du compte.
- **La FAQ officielle indique que les coordonnées et les informations de carte de crédit/débit sont utilisées pour la création du compte et la vérification d'identité.** Une carte est donc exigée.
- Risque supplémentaire : carte enregistrée pouvant être facturée si une ressource payante est créée par erreur ou si les limites « Always Home Region » ne sont pas respectées.

**Adéquation** : **écarté** de la solution préférée sans carte. Techniquement généreux (20 Go, 10 To egress) mais incompatible avec la règle « aucune carte ».

---

### 2.7 Firebase Storage — exclu (Blaze obligatoire + facturation automatique)

- **Le plan Spark ne permet pas d'utiliser Cloud Storage** ; toute utilisation passe par **Blaze** (pay-as-you-go) avec un compte de facturation.
- Des quotas sans coût existent sur Blaze (ex. 5 Go, 100 Go/mois download selon le type de bucket), mais **tout dépassement est facturé automatiquement** au compte de facturation, sans plafond dur par défaut.
- Authentification, règles de sécurité et SDK Flutter excellents, mais le modèle de facturation viole les règles $0 / pas de carte / pas de facturation automatique.

**Adéquation** : **exclu** pour ce projet à budget strictement 0 $.

---

### 2.8 Hugging Face Hub — exclu (pas un backend média applicatif)

- 100 Go de stockage privé gratuit pour un compte/organisation, public best-effort ; PRO à 9 $/mois pour 1 To privé + pay-as-you-go.
- Accès privé par token/compte, pas par URLs signées courtes adaptées à un lecteur mobile ; pas de CDN vidéo applicatif ni de gestion de segments HLS/streaming.
- Risque de facturation faible sur le gratuit, mais l'architecture ne correspond pas au besoin `Flutter → FastAPI → stockage privé → flux vidéo`.

**Adéquation** : **exclu** comme stockage principal ; éventuellement pour distribuer des datasets publics de recherche, pas des vidéos d'application.

---

### 2.9 GitHub Releases / dépôts — exclus (conditions d'utilisation)

- Fichiers Git : avertissement > 50 Mo, blocage > 100 Mo ; dépôts recommandés < 1 Go, fortement < 5 Go. Les Releases peuvent porter de gros binaires, mais **l'AUP GitHub interdit d'utiliser GitHub comme CDN ou pour un hébergement excessif**.
- Pas de buckets privés avec URLs signées courtes pour une application mobile ; diffusion binaire non maîtrisée.

**Adéquation** : **exclu**. Risque de suspension du compte, aucune garantie de disponibilité/streaming, pas de contrôle d'accès signé.

---

### 2.10 Storj — exclu (essai seulement)

- **Essai gratuit de 30 jours**, pas de palier gratuit permanent ; ensuite paiement requis (5 $/mois minimum, stockage/egress 7 $/To), avec règles de rétention minimale et frais de suppression anticipée.
- S3 compatible et URLs présignées, mais viole la règle « gratuité permanente sans carte ».

**Adéquation** : **exclu** (essai temporaire pouvant devenir payant).

---

### 2.11 AWS S3 (+ CloudFront) — exclu (egress coûteux)

- Stockage variable selon région/classe/paliers ; exemple officiel de transfert sortant S3 Europe (Irlande) : **0,09 $/Go** ; requêtes et gestion en plus ; CloudFront a sa propre tarification.
- Sécurité et écosystème de référence, mais le streaming vidéo mobile rend l'egress dominant et coûteux ; pas de palier gratuit permanent vérifié ici.

**Adéquation** : **exclu** pour un budget 0 $.

---

### 2.12 MinIO (auto-hébergé) — exclu de la production cloud

- Logiciel S3 compatible open source, gratuit en licence, pratique pour le développement/test local.
- Nécessite serveur, disques, sauvegardes, TLS, disponibilité, bande passante : pas une solution cloud gratuite clé en main, et coût d'exploitation non nul.

**Adéquation** : **outil de test local uniquement**, pas de production mobile à 0 $.

---

## 3. Fournisseurs sans carte bancaire — synthèse

| Fournisseur | Carte à l'inscription | Gratuité permanente | Convient comme stockage principal Sport Energy |
|---|---|---|---|
| **Backblaze B2** | **Non** (« No credit card required ») | Oui (10 Go) | **Oui — recommandé** |
| **Supabase Storage Free** | Non requis pour le plan Free (pas de mention explicite) | Oui (1 Go, pause après inactivité) | Repli pour mini-catalogue |
| **ImageKit Free** | Non visible à l'inscription (à confirmer) | Oui (3 Go / 20 Go bande passante) | Alternative ciblée |
| **Cloudinary Free** | **Non** (« No credit card required ») | Oui (25 crédits) | Non comme stockage principal ; vignettes possibles |
| **Hugging Face Hub** | Non | Oui (100 Go privés) | Non (pas un CDN/streaming applicatif) |
| **GitHub** | Non | Oui mais usage limité | Non (AUP, pas d'URLs signées) |
| Cloudflare R2 | **Oui en pratique** (checkout) | 10 Go mais activation carte | Non (décision utilisateur) |
| Oracle Cloud | **Oui** (vérification) | 20 Go | Non (carte) |
| Firebase Storage | **Oui** (Blaze) | Quotas sur Blaze seulement | Non (facturation auto) |
| Storj | Oui après essai | Non (30 jours) | Non |
| AWS S3 | Oui | Non vérifié | Non (egress) |

---

## 4. Recommandation

1. **Principal : Backblaze B2** — bucket privé unique `sport-energy-media`, compte sans moyen de paiement, plafonds **Caps & Alerts** configurés et vérifiés, quotas applicatifs stricts dans FastAPI, clés applicatives scopées au bucket dans les variables d'environnement backend. Candidat recommandé combinant gratuité permanente (10 Go), **absence de carte**, stockage privé, URLs signées et compatibilité S3/FastAPI pour un vrai volume vidéo (egress gratuit = 3× le stockage moyen : 6/15/30 Go/mois pour 2/5/10 Go moyens). La documentation ne garantit pas un coût 0 $ absolu en toutes circonstances ; voir `FREE_TIER_COST_RISK_REPORT.md`.
2. **Repli : Supabase Storage Free** — uniquement pour un mini-catalogue de vignettes ou quelques clips < 50 Mo et < 1 Go au total, avec surveillance de la pause après 7 jours d'inactivité.
3. **Complément éventuel (pas principal) : Cloudinary Free ou ImageKit Free** — transformations/vignettes à très faible volume ; ne pas y placer les masters vidéo ni les variantes HLS.
4. **Exclus :** Cloudflare R2 (carte requise à l'activation), Oracle Cloud (carte), Firebase Storage (Blaze + facturation automatique), Storj (essai), AWS S3 (egress), GitHub (AUP), Hugging Face (pas de streaming applicatif), MinIO (pas de production cloud).

> **Aucun fournisseur n'est « gratuit à usage illimité ».** Pour Backblaze B2, la documentation confirme des plafonds quotidiens qui bloquent certaines requêtes (403), mais pas une garantie de coût 0 $ absolue : Class D (Event Notifications uniquement) n'est pas plafonnable, les charges peuvent être illimitées sans plafonds, et le traitement d'un compte sans carte n'est pas explicitement spécifié. Une carte ajoutée rendrait les dépassements (stockage > 10 Go, egress > 3× stockage moyen, Class D si Event Notifications activées) facturables. Le détail des contrôles est dans `FREE_TIER_COST_RISK_REPORT.md`.

---

## 5. Sources officielles consultées (24/12/2026)

- Backblaze B2 — tarification : https://www.backblaze.com/cloud-storage/pricing
- Backblaze B2 — tarification des transactions (Class A/B/C/D) : https://www.backblaze.com/cloud-storage/transaction-pricing
- Backblaze B2 — inscription (« No credit card required ») : https://www.backblaze.com/sign-up/cloud-storage
- Backblaze B2 — plafonds et alertes : https://www.backblaze.com/docs/cloud-storage-data-caps-and-alerts
- Backblaze B2 — créer/gérer les plafonds : https://www.backblaze.com/docs/cloud-storage-create-and-manage-caps-and-alerts
- Backblaze B2 — erreurs API (403, plafonds) : https://www.backblaze.com/docs/cloud-storage-native-api-error-handling-and-status-codes
- Backblaze B2 — conditions d'utilisation (accumulation de frais) : https://www.backblaze.com/company/policy/terms-of-service
- Backblaze B2 — documentation buckets (`allPrivate`) : https://www.backblaze.com/docs/cloud-storage-buckets
- Backblaze B2 — API `b2_get_download_authorization` (jetons de préfixe, 1 s–604 800 s, 403 `transaction_cap_exceeded`) : https://www.backblaze.com/apidocs/b2-get-download-authorization
- Backblaze B2 — API `b2_download_file_by_name` (403 `download_cap_exceeded` / `transaction_cap_exceeded`) : https://www.backblaze.com/apidocs/b2-download-file-by-name
- Cloudflare R2 — tarification et démarrage : https://developers.cloudflare.com/r2/pricing/ , https://developers.cloudflare.com/r2/get-started/
- Cloudflare — audit réel du compte : `docs/cloud-media/CLOUDFLARE_R2_ACCOUNT_AUDIT.md`
- Supabase — tarification : https://supabase.com/pricing
- Supabase — facturation et quotas : https://supabase.com/docs/guides/platform/billing-on-supabase
- Supabase — Storage : https://supabase.com/docs/guides/storage
- ImageKit — plans : https://imagekit.io/plans/
- ImageKit — fonctionnement de la tarification et limites Free : https://imagekit.io/docs/how-pricing-works
- ImageKit — sécurité de base, URLs signées, fichiers privés : https://imagekit.io/docs/media-delivery-basic-security
- Cloudinary — tarification : https://cloudinary.com/pricing
- Cloudinary — comparaison des plans / FAQ : https://cloudinary.com/compare-plans
- Firebase — tarification : https://firebase.google.com/pricing
- Firebase — documentation Storage : https://firebase.google.com/docs/storage
- Oracle Cloud — ressources Always Free : https://docs.oracle.com/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm
- Hugging Face — tarification : https://huggingface.co/pricing
- GitHub — fichiers volumineux : https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github
- GitHub — politique d'utilisation acceptable : https://docs.github.com/en/site-policy/acceptable-use-policies/github-acceptable-use-policies
- Storj — tarification : https://www.storj.io/pricing
- AWS S3 — tarification : https://aws.amazon.com/s3/pricing/
- MinIO — documentation : https://min.io/docs/minio/linux/index.html

> Les prix, quotas et conditions évoluent. Toute création de compte, activation ou upload devra être revalidée sur les pages officielles et approuvée explicitement par l'utilisateur au préalable.

---

## 6. AUDIT_CORRECTIONS_AND_VERIFIED_ASSUMPTIONS

### 6.1 Corrections apportées (24/12/2026)

| Affirmation antérieure | Constat vérifié sur les pages officielles | Correction |
|---|---|---|
| « Chaque segment HLS est un appel Class D » / « Class D = téléchargements » | **Class D** couvre uniquement les **Outbound Calls / Event Notifications**. Les téléchargements S3 (`GetObject`, `HeadObject`), les requêtes HTTP Range et les GET de segments/playlists HLS sont des opérations **Class B**, gratuites en pay-as-you-go. | Toute mention « segment HLS = Class D » supprimée. HLS reste déconseillé au démarrage pour complexité, transcodage, stockage et egress, **pas** pour un coût Class D par segment. |
| « Sans carte, le dépassement ne peut pas être facturé » / « risque de facture automatique nul » | La documentation ne garantit pas cela. Sans plafonds, « unlimited charges can accrue ». Les plafonds ne peuvent pas être définis pour Class D. Les Conditions d'utilisation indiquent que les frais d'usage continuent de s'accumuler jusqu'à suppression des données/clôture du compte. | Formulation nuancée : les plafonds quotidiens bloquent certaines requêtes (403), mais **aucune garantie officielle de coût 0 $ absolue** n'est affirmée. Le comportement de facturation d'un compte sans carte reste à confirmer dans la console. |
| « ~30 Go/mois d'egress gratuit » sans préciser la condition | L'egress gratuit est **3× le stockage moyen mensuel** (moyenne calculée sur les octets-heures du cycle). | 2 Go → 6 Go/mois ; 5 Go → 15 Go/mois ; 10 Go → 30 Go/mois. La capacité de stockage (10 Go) et la capacité de téléchargement mensuelle sont distinguées. |

### 6.2 Hypothèses vérifiées et calculs de capacité

- **Stockage gratuit** : 10 Go maximum (tous objets, versions, variantes, vignettes, segments HLS confondus). Au-delà : 6,95 $/To-mois (~0,00695 $/Go-mois) ; une note de bas de page de la page transactions indique 0,005 $/Go-mois — écart signalé, estimation conservative retenue à 6,95 $/To.
- **Egress gratuit mensuel** = 3 × stockage moyen mensuel en Go. Il suppose que le stockage moyen est atteint sur tout le cycle de facturation ; un upload en milieu de mois abaisse la moyenne et donc le quota gratuit.
- **Hypothèses vidéo** (unités décimales, 1 Go = 1 000 Mo) :
  - 720p H.264 à 1 500 kbit/s = 187,5 ko/s → clip de 30 s = **5,625 Mo** ;
  - 480p H.264 à 800 kbit/s = 100 ko/s → clip de 30 s = **3,0 Mo**.
- **Vues mensuelles théoriques** (egress / taille du clip, sans cache client, sans vignettes, sans surcoût des playlists/segments HLS) :

| Stockage moyen | Egress gratuit/mois | Vues 720p 30 s (1 500 kbit/s) | Vues 480p 30 s (800 kbit/s) |
|---:|---:|---:|---:|
| 2 Go | 6 Go | ~1 066 | ~2 000 |
| 5 Go | 15 Go | ~2 666 | ~5 000 |
| 10 Go | 30 Go | ~5 333 | ~10 000 |

- **Sources wger locales actuelle** (~1,08 Go, non éligibles) : egress gratuit ~3,25 Go/mois, soit ~578 vues 720p ou ~1 083 vues 480p théoriques.
- Le cache Flutter (LRU 500 Mo, vignettes, prefetch Wi-Fi opt-in) réduit l'egress réel ; ces chiffres restent des ordres de grandeur à mesurer.

### 6.3 Points à confirmer en console (aucune vérification effectuée, aucun compte créé)

1. Catégories exactes de plafonds proposées dans **Caps & Alerts** pour le compte (stockage, Class A/B/C, bande passante de téléchargement) et leur comportement en 403.
2. Absence de tout moyen de paiement, et traitement effectif d'un éventuel dépassement sur compte sans carte (la documentation ne le spécifie pas explicitement).
3. Tarif exact applicable au moment d'une éventuelle souscription et comportement du stockage au-delà de 10 Go sans carte.
4. Laisser les **Event Notifications désactivées** pour maintenir Class D à zéro.

### 6.4 Éléments inchangés

Architecture recommandée (Backblaze B2, bucket privé `sport-energy-media`, FastAPI auth + URLs signées, MongoDB métadonnées uniquement, streaming Flutter + cache intelligent, Computer Vision intacte) et règle de droits (0 média autorisé, aucun upload) **inchangés**. Aucun bucket, clé, paiement, upload ou réglage de compte n'a été créé ou modifié.
