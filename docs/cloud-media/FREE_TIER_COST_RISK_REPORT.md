# Rapport de risque de coût — offres gratuites de stockage média Sport Energy

- Date : **24/12/2026**
- Budget cible : **0 $ strict**
- Statut : **analyse uniquement** — aucun compte créé, aucun moyen de paiement ajouté, aucun bucket, aucune clé, aucun upload, aucune modification de compte Cloudflare ou MongoDB.
- Principe directeur : **aucune solution n'est gratuite à usage illimité.** Une offre « gratuite » peut soit **bloquer l'opération** au-delà des quotas (risque de disponibilité réel, sans garantie automatique d'absence de facture), soit **facturer** si un moyen de paiement est présent, si un plan payant/trial est activé ou si des charges s'accumulent sans plafond.

---

## 1. Règles financières imposées

Interdictions absolues dans ce projet :

- ne pas ajouter de moyen de paiement (carte bancaire, débit, PayPal, virement) ;
- ne pas souscrire de plan payant ni activer un service payant ;
- ne pas mettre à niveau un compte (« upgrade ») ;
- ne pas créer de ressource payante ;
- ne pas activer la facturation automatique ;
- ne pas accepter un essai qui se convertit automatiquement en payant ;
- ne pas acheter de domaine ;
- ne pas provisionner d'infrastructure avant approbation explicite.

Conséquence : tout fournisseur exigeant une carte est **écarté** (Cloudflare R2 dans l'état audité du compte, Oracle Cloud, Firebase Storage/Blaze, Storj après essai, AWS S3). Toute dépense future, même minime, devra être une décision explicite de l'utilisateur, jamais une conséquence cachée d'un dépassement.

---

## 2. Matrice des risques par fournisseur

| Fournisseur | Ce qui peut déclencher un coût | Comportement sans moyen de paiement | Risque de facture automatique | Niveau |
|---|---|---|---|---|
| **Backblaze B2** (candidat recommandé) | Stockage > 10 Go ; egress > 3× stockage moyen mensuel ; **Class D = Event Notifications uniquement** > 2 500/jour ; ajout ultérieur d'une carte ; absence ou mauvaise configuration des plafonds | Class A/B/C **gratuites** (dont téléchargements `GetObject`, Range et GET HLS en Class B). Plafonds quotidiens (stockage + Class A/B/C ; erreurs `403 transaction_cap_exceeded`, `403 download_cap_exceeded`, erreur de plafond de stockage) qui **bloquent** les requêtes concernées. **Class D non plafonnable** → laisser Event Notifications désactivées. Le comportement de facturation d'un compte **sans carte** n'est pas explicitement spécifié ; sans plafonds, des charges illimitées peuvent s'accumuler. Stockage > 10 Go sans carte à confirmer en console | **Non confirmé comme nul sans carte** ; **oui si une carte est ajoutée** ou si des charges s'accumulent sans plafond | **À encadrer** : faible si plafonds vérifiés et Event Notifications désactivées ; non maîtrisé si plafonds absents ou carte ajoutée |
| **Supabase Storage Free** | Stockage > 1 Go ; egress > 5 Go + 5 Go cached ; fichier > 50 Mo ; base > 500 Mo ; inactivité 7 jours | Restrictions Fair Use (pause, lecture seule, HTTP 402) ; listing/suppression possibles pour libérer l'espace ; pas de facturation automatique documentée sur Free | **Non documenté sur le plan Free** ; **Oui après passage volontaire à un plan payant** | **Faible** (disponibilité) ; **moyen** si upgrade payant |
| **ImageKit Forever Free** | Bande passante > 20 Go/mois ; stockage > 3 Go ; VPU > 500/mois ; extension units > 650/mois ; upload vidéo > 100 Mo | « Corresponding functionality will stop » jusqu'au mois suivant ou à l'upgrade ; limites mensuelles réinitialisées le 1er du mois | **Non sur le plan Free** (arrêt de fonctionnalité) ; overage autorisé seulement sur plan Lite payant | **Faible** ; **moyen** si passage Lite |
| **Cloudinary Free** | 25 crédits/mois consommés par transformations, stockage managé, bande passante, traitement vidéo SD/HD ; vidéo lourde | Limites « souples » : relance pour upgrade ; comportement exact au-delà des quotas non garanti comme arrêt net ; aucun prélèvement automatique documenté sans carte | **Non documenté comme nul sans carte** ; **oui si upgrade volontaire** | **Faible à moyen** (comportement soft limit opaque) |
| **Cloudflare R2** | Stockage > 10 Go-mois ; Class A > 1 M ; Class B > 10 M ; changement tarifaire 2027 | **Activation R2 impossible sans checkout/moyen de paiement** sur le compte audité | **Oui** après activation (moyen de paiement requis) | **Élevé / exclu** |
| **Oracle Cloud Always Free** | Carte enregistrée ; ressources hors « Always Free » ; erreurs de configuration ; volumes/instances payants | Carte exigée à l'inscription/vérification ; ressources payantes possibles | **Oui** (carte au dossier) | **Élevé / exclu** |
| **Firebase Storage** | Cloud Storage impossible sur Spark ; Blaze requis ; dépassement des quotas sans coût facturé au compte | Compte de facturation obligatoire ; dépassement facturé automatiquement | **Oui** | **Élevé / exclu** |
| **Storj** | Essai 30 jours puis plan payant (5 $/mois min) ; stockage/egress 7 $/To ; rétention minimale | Essai seulement ; carte nécessaire pour continuer | **Oui après essai** | **Élevé / exclu** |
| **AWS S3 / CloudFront** | Stockage, requêtes, egress 0,09 $/Go (ex. Europe Irlande), CDN | Facturation à l'usage | **Oui** | **Élevé / exclu** |
| **Hugging Face Hub** | Stockage privé au-delà de 100 Go gratuit ; passage PRO 9 $/mois ; pay-as-you-go | Gratuit limité ; pas de streaming applicatif adapté | Faible sur gratuit ; **oui si PRO activé** | **Faible mais inadapté** |
| **GitHub Releases** | Aucune facturation de bande passante | Risque **non financier** : suspension/violation AUP (usage CDN/hébergement excessif) | Non | **Non financier / exclu** |
| **MinIO auto-hébergé** | Serveur, disques, électricité, sauvegardes, bande passante | Pas de facture cloud mais coût d'exploitation réel | Non (coûts directs) | **Hors périmètre cloud gratuit** |

---

## 3. Scénarios détaillés de coût

### 3.1 Backblaze B2 (fournisseur recommandé)

#### Scénario A — Stockage au-delà de 10 Go

- **Déclencheur** : total des objets du bucket > 10 Go.
- **Sans carte** : le compte non payant est soumis aux plafonds quotidiens ; la documentation API mentionne une erreur 403 liée au plafond de stockage. Le comportement exact de B2 pour le stockage au-delà de 10 Go sur un compte sans carte (refus d'upload, restriction ou accumulation de charges) **doit être vérifié dans la console B2 avant tout upload**, sans ajouter de moyen de paiement. À traiter comme bloquant par défaut.
- **Avec carte** : facturation à ~0,00695 $/Go-mois (6,95 $/To-mois, octet-heure, sans minimum). Exemple : 20 Go → ~0,07 $/mois hors taxes ; 100 Go → ~0,70 $/mois.
- **Contrôles** : budget backend 8 Go (marge sous 10 Go) ; refus d'upload si l'objet ferait dépasser le budget ; suivi mensuel ; pas de dérivés inutiles ; nettoyage des versions obsolètes après validation.

#### Scénario B — Egress au-delà de 3× le stockage moyen

- **Déclencheur** : téléchargements mensuels > 3 × stockage moyen. Attention : **le quota gratuit diminue si le stockage diminue** (2 Go stockés → ~6 Go/mois gratuits ; 10 Go → ~30 Go/mois).
- **Sans carte** : compte non payant soumis aux plafonds ; les téléchargements peuvent être bloqués avec `403 download_cap_exceeded` (ou `transaction_cap_exceeded` selon l'opération). La documentation **ne confirme pas explicitement** qu'un compte sans moyen de paiement ne peut jamais accumuler de frais ; les Conditions d'utilisation indiquent que les frais d'usage continuent de s'accumuler jusqu'à suppression des données/clôture du compte. Ne pas affirmer « aucun prélèvement possible » comme une garantie.
- **Avec carte** : 0,01 $/Go au-delà. Exemple : 100 Go d'egress avec 10 Go stockés → (100 − 30) × 0,01 = **0,70 $** ; 1 To d'egress → ~9,70 $. Les partenaires CDN gratuits ne doivent pas être activés sans accord (conditions et compte requis).
- **Contrôles** : cache Flutter LRU 500 Mo + cache vignettes ; prefetch Wi-Fi opt-in uniquement, jamais de prefetch mobile automatique ; lecture progressive plutôt que HLS ; limite de débit/quotas ; surveillance de l'egress réel dans la console ; URLs signées courtes pour limiter le partage ; pas de boucle de retry.

#### Scénario C — Opérations Class D et Event Notifications

- **Correction d'audit vérifiée** : **Class D ne concerne que les « Outbound Calls / Event Notifications »** (webhooks sortants). Les téléchargements (`GetObject`, `HeadObject`), les requêtes HTTP Range et **chaque GET de playlist/segment HLS** sont des opérations **Class B, gratuites** en pay-as-you-go. Class A (uploads/écritures) et Class C (listings/gestion) sont également gratuites.
- **Déclencheur** : uniquement si des **Event Notifications** sont configurées (non nécessaires au démarrage). Tarif : 2 500/jour gratuites, puis 0,004 $/10 000. **Les plafonds de données ne peuvent pas être définis pour Class D**.
- **Sans carte / avec carte** : sans Event Notifications, Class D = 0. Si elles étaient activées, le dépassement serait facturable selon le tarif, sans possibilité de plafonnement Class D ; la documentation ne confirme pas de protection automatique à 0 $.
- **Contrôles** : laisser les **Event Notifications désactivées** ; aucun webhook sortant ; pas de polling automatique ; tests vérifiant qu'une seconde lecture ne génère pas de requête réseau. Aucun plafond Class D n'est lié à la lecture ou à HLS.

#### Scénario D — Ajout d'un moyen de paiement (interdit dans ce lot)

- **Déclencheur** : ajout d'une carte, même « pour vérifier » ou « pour débloquer un test ».
- **Effet** : les dépassements de stockage/egress et de Class D (si Event Notifications étaient activées) deviennent facturables selon la tarification ; le risque de facture augmente. Les plafonds quotidiens peuvent bloquer certaines requêtes, mais ne constituent pas une garantie formelle de coût 0 $.
- **Contrôle** : aucun ajout de carte. Si l'utilisateur envisage plus tard un plan payant, décision explicite et chiffrée séparée.

#### Scénario E — Facturation arrondie, taxes, change

- La facturation est arrondie à l'unité supérieure, taxes possibles, devise USD. La page tarifaire mentionne « Credit card or invoice » comme moyens de paiement, et les Conditions prévoient l'accumulation des frais d'usage jusqu'à suppression des données/clôture. L'absence de carte à l'inscription (« No credit card required ») **ne constitue pas une garantie documentée d'absence totale de facturation**.
- **Contrôle** : ne jamais activer de plan payant sans accord écrit de l'utilisateur ; vérifier dans la console l'absence de moyen de paiement et le comportement exact en cas de dépassement.

#### Scénario F — Plafonds et alertes mal configurés

- **Déclencheur** : réglages **Caps & Alerts** laissés par défaut ou modifiés par erreur.
- **Effet** : la documentation indique que sans plafonds, l'usage est illimité et des charges illimitées peuvent s'accumuler. Les plafonds documentés (stockage, Class A/B/C) renvoient un 403 quand ils sont atteints ; **Class D ne peut pas être plafonnée**. Les catégories exactes et le comportement de dépassement doivent être vérifiés dans la console.
- **Contrôle** : à la création du compte (après approbation), inspecter **avant tout upload** les plafonds quotidiens, les alertes (75 %/100 %), le mode de dépassement, l'absence de moyen de paiement, et laisser Event Notifications désactivées. Les compteurs se réinitialisent quotidiennement à 12:00 AM GMT et une modification de plafond peut prendre jusqu'à 10 minutes à s'appliquer. Documenter les valeurs observées. Ne jamais choisir une option « auto-pay » ou « upgrade automatique ».

### 3.2 Supabase Storage Free

- **Déclencheur** : stockage > 1 Go, egress > 5 Go (+5 Go cached), fichier > 50 Mo, base > 500 Mo, inactivité > 7 jours.
- **Effet** : notifications puis restrictions Fair Use (pause, lecture seule, HTTP 402) ; pas de débit automatique de dépassement documenté sur le plan Free ; les API de suppression/listing restent disponibles pour libérer l'espace.
- **Risque résiduel** : passage accidentel à un plan payant (facturation à l'usage) ou activation d'add-ons ; carte requise uniquement si upgrade volontaire. Ne jamais upgrade.
- **Contrôles** : ne pas utiliser comme stockage principal ; si repli mini-catalogue, plafond backend 800 Mo, fichiers < 50 Mo, surveillance egress, ping d'activité si nécessaire (sans automatisation payante), aucune carte enregistrée.

### 3.3 ImageKit Forever Free

- **Déclencheur** : > 20 Go bande passante/mois, > 3 Go stockage, > 500 VPU/mois, > 650 extension units/mois, upload vidéo > 100 Mo.
- **Effet** : la fonctionnalité concernée s'arrête jusqu'au mois suivant ; limites mensuelles réinitialisées le 1er du mois. Overage autorisé seulement sur plan Lite payant.
- **Risque résiduel** : passage accidentel au plan Lite (9 $/mois + overage) ; carte si upgrade.
- **Contrôles** : ne pas activer de plan ; vérifier l'absence de carte à l'inscription ; suivre VPU/egress dans la console ; si utilisé, réserver aux vignettes/très petits clips ; ne jamais activer l'overage.

### 3.4 Cloudinary Free

- **Déclencheur** : épuisement des 25 crédits/mois (stockage/bande passante/transformations/traitement vidéo).
- **Effet** : limites « soft » avec relance pour upgrade ; la politique exacte au-delà des quotas n'est pas un arrêt net garanti et aucun prélèvement automatique sans carte n'est documenté.
- **Risque résiduel** : passage à un plan payant ou achat de crédits ; vidéo lourde coûteuse en crédits ; `private_download_url` double la bande passante.
- **Contrôles** : ne pas utiliser pour la vidéo principale ; si vignettes, plafonner à quelques crédits ; ne jamais enregistrer de carte ni accepter d'offre payante ; surveiller le compteur de crédits.

### 3.5 Cloudflare R2 (exclu)

- **Déclencheur** : clic sur `Activate R2`, ajout de moyen de paiement, création de bucket.
- **Effet** : abonnement R2 activé ; stockage > 10 Go-mois, Class A/B au-delà des inclus facturés ; tarif 0,0185 $/Go-mois pour nouveaux abonnements pay-as-you-go à partir du 01/01/2027 (période transitoire pour existants).
- **Contrôle** : **aucune activation**, aucune carte ajoutée, aucune modification du compte Cloudflare. Audit réalisé en lecture seule uniquement.

### 3.6 Oracle Cloud Always Free (exclu)

- **Déclencheur** : création de compte (carte de crédit/débit pour vérification), création de ressources payantes hors Always Free, dépassement des limites de région home.
- **Effet** : carte enregistrée ; facturation possible sur ressources payantes ou erreurs ; risque de suspension/upgrade.
- **Contrôle** : aucun compte Oracle créé ; aucun essai.

### 3.7 Firebase Storage (exclu)

- **Déclencheur** : tentative d'utiliser Cloud Storage (impossible sur Spark) → passage Blaze ; dépassement des quotas sans coût.
- **Effet** : compte de facturation requis ; **dépassement facturé automatiquement**.
- **Contrôle** : ne pas créer de projet Firebase Storage, ne pas passer sur Blaze, ne pas accepter de crédits/essais liés à la facturation.

### 3.8 Storj (exclu)

- **Déclencheur** : inscription à l'essai 30 jours, poursuite après essai.
- **Effet** : conversion en plan payant (5 $/mois minimum) ; stockage/egress 7 $/To ; frais de suppression anticipée/rétention minimale.
- **Contrôle** : ne pas créer de compte ni d'essai.

### 3.9 AWS S3 (exclu)

- **Déclencheur** : création de bucket, egress (ex. 0,09 $/Go Europe Irlande), requêtes, CloudFront.
- **Effet** : facturation à l'usage, potentiellement élevée en streaming vidéo.
- **Contrôle** : ne pas créer de compte/bucket AWS.

### 3.10 GitHub Releases (exclu)

- **Déclencheur** : dépôt > 1–5 Go, fichiers > 50/100 Mo, usage CDN intense.
- **Effet** : pas de facture, mais avertissements, blocages de push, suspension pour violation AUP (GitHub interdit l'usage comme CDN/hébergement excessif).
- **Contrôle** : ne pas héberger les médias sur GitHub ; conserver uniquement le code et éventuellement de petits assets de build.

### 3.11 Hugging Face Hub (exclu du rôle principal)

- **Déclencheur** : dépassement du stockage privé gratuit (100 Go), activation PRO 9 $/mois ou pay-as-you-go.
- **Effet** : limites de stockage ou facturation si PRO/pay-as-you-go activé.
- **Contrôle** : ne pas utiliser comme backend média applicatif ; ne pas activer PRO.

### 3.12 Coûts hors fournisseur cloud

Même sans facture cloud, certains coûts ou risques existent :

- **Données mobiles de l'utilisateur** si l'app télécharge sans consentement → préfetch Wi-Fi uniquement opt-in, aucun prefetch mobile automatique.
- **Stockage du téléphone** si le cache ou les téléchargements hors-ligne dépassent les quotas → LRU 500 Mo, espace épinglé plafonné, nettoyage à 80 %.
- **Coût d'hébergement du backend FastAPI / PC de test** (électricité, connexion Internet) → non facturé par le fournisseur média, mais réel ; aucune infrastructure payante à provisionner maintenant.
- **Temps humain** de modération des droits, transcodage, tests terrain → non financier mais à budgéter dans la planification.

---

## 4. Contrôles obligatoires avant toute activation ou upload

Ces contrôles sont **non encore exécutés** (aucune ressource créée) et devront l'être après approbation explicite :

1. **Aucun moyen de paiement** enregistré sur le compte B2 ; vérifier l'absence de carte et refuser toute invite d'ajout.
2. **Caps & Alerts** inspectés et réglés en mode blocage ; noter les catégories et plafonds quotidiens (stockage, Class A/B/C ; la documentation API mentionne aussi le plafond de téléchargement) ; confirmer le comportement stockage/egress au-delà du gratuit **sans ajouter de carte** ; **Class D non plafonnable → Event Notifications laissées désactivées**.
3. **Budgets backend** actifs avant le premier upload : stockage ≤ 8 Go, egress ≤ 10 Go/mois, upload max 100 Mo (ou moins), TTL URL 300–600 s ; pas de budget Class D de lecture (sans objet), Event Notifications désactivées pour maintenir Class D à 0.
4. **Upload désactivé par défaut** (`MEDIA_UPLOAD_ENABLED=false`) et protégé par rôle admin ; aucune route publique d'écriture.
5. **Gate de droits** : aucun upload sans `rights_status = authorized_for_reuse` + `production_approved = true` + preuve documentée. État actuel : **0 média éligible**.
6. **Cache Flutter** : LRU 500 Mo, nettoyage à 80 %, cache vignettes séparé, prefetch Wi-Fi opt-in, aucun prefetch mobile automatique, pas de boucle de retry.
7. **Streaming simple** : MP4 progressif + Range d'abord ; HLS multi-segments seulement après validation des droits, mesure du surcoût stockage/egress, test terrain et vérification des plafonds ; les GET de segments HLS sont **Class B gratuites**.
8. **Journalisation sans secret** et vérification régulière des logs ; aucune URL signée complète en clair.
9. **Surveillance mensuelle** : stockage, egress, plafonds/erreurs 403, alertes B2 ; vérifier que les Event Notifications restent désactivées (Class D = 0 attendue) ; arrêt des ajouts de contenu si la marge devient faible.
10. **Procédure d'incident** : si un plafond est atteint, ne pas ajouter de carte ni upgrade ; désactiver les uploads, purger les versions obsolètes, réduire les variantes, attendre le reset ou décider explicitement d'un plan payant ; vérifier l'absence de frais accumulés.

---

## 5. Conclusion

- **Backblaze B2 reste le candidat recommandé, mais le risque de facture automatique nul sans moyen de paiement n'est pas confirmé par la documentation officielle.** Ce qui est documenté : Class A/B/C gratuites (dont téléchargements, Range et HLS en Class B), plafonds quotidiens bloquants en 403 (stockage et Class A/B/C, avec erreurs `download_cap_exceeded` / `transaction_cap_exceeded`), Class D limitée aux Event Notifications et non plafonnable, charges illimitées possibles sans plafonds, Conditions prévoyant l'accumulation des frais d'usage jusqu'à suppression/clôture, et comportement de facturation d'un compte sans carte non explicitement spécifié. **Statut : risque faible si les plafonds sont vérifiés en console, si Event Notifications restent désactivées et si la règle « ne jamais ajouter de carte » est maintenue — pas une garantie contractuelle de 0 $.**
- **Le risque n'est pas nul pour la disponibilité** : au plafond, les vidéos peuvent ne plus être servies (`403`). Le cache Flutter et des quotas stricts limitent ce risque ; l'application doit dégrader proprement.
- **Toute autre option retenue comme principale** (R2, Firebase, Oracle, Storj, AWS) implique une carte ou une facturation à l'usage et viole les règles de ce lot. Supabase Free, ImageKit Free et Cloudinary Free restent des options secondaires à quotas bloquants/souples ; leur comportement de facturation au-delà des quotas n'est pas garanti comme un coût nul.
- **Aucun média n'étant autorisé aujourd'hui, aucun upload ne doit avoir lieu.** La première étape après approbation n'est pas l'upload, mais la validation des droits et la vérification des plafonds du compte B2.

---

## 6. Sources officielles consultées (24/12/2026)

- Backblaze B2 — tarification : https://www.backblaze.com/cloud-storage/pricing
- Backblaze B2 — tarification des transactions (Class A/B/C/D) : https://www.backblaze.com/cloud-storage/transaction-pricing
- Backblaze B2 — inscription (« No credit card required ») : https://www.backblaze.com/sign-up/cloud-storage
- Backblaze B2 — plafonds et alertes : https://www.backblaze.com/docs/cloud-storage-data-caps-and-alerts
- Backblaze B2 — créer/gérer les plafonds et alertes : https://www.backblaze.com/docs/cloud-storage-create-and-manage-caps-and-alerts
- Backblaze B2 — erreurs API et codes HTTP (403, plafonds) : https://www.backblaze.com/docs/cloud-storage-native-api-error-handling-and-status-codes
- Backblaze B2 — API téléchargement par nom (403 `download_cap_exceeded` / `transaction_cap_exceeded`) : https://www.backblaze.com/apidocs/b2-download-file-by-name
- Backblaze B2 — API autorisation de téléchargement (403 `transaction_cap_exceeded`) : https://www.backblaze.com/apidocs/b2-get-download-authorization
- Backblaze B2 — Conditions d'utilisation (frais d'usage, suspension, suppression) : https://www.backblaze.com/company/policy/terms-of-service
- Article d'aide B2 sur les plafonds (quotas anciens, indicatif seulement) : https://help.backblaze.com/hc/en-us/articles/217931138-How-to-use-B2-data-caps-alerts

---

## 7. AUDIT_CORRECTIONS_AND_VERIFIED_ASSUMPTIONS

### 7.1 Corrections apportées

| Scénario / section antérieure | Erreur | Correction |
|---|---|---|
| Matrice B2 « Class D > 2 500/jour » | Class D présentée comme liée aux téléchargements. | **Class D = Event Notifications uniquement.** Les téléchargements (`GetObject`, `HeadObject`), Range et GET de segments/playlists HLS sont **Class B gratuites**. |
| Scénario C « appels de téléchargement (GET, HEAD) > 2 500/jour » | Faux ; calcul ~1,20 $/mois et plafond 2 000/jour sans objet. | Réécrit : Class D = webhooks sortants uniquement ; laisser Event Notifications désactivées pour Class D = 0 ; non plafonnable. |
| Scénario B « aucun prélèvement automatique sans moyen de paiement » | Non confirmé par la documentation. | Remplacé par : blocage possible via `403 download_cap_exceeded`, mais comportement de facturation d'un compte sans carte non explicitement spécifié ; les Conditions prévoient l'accumulation de frais d'usage. |
| Scénario E « sans plan payant, aucun de ces frais ne s'applique » | Trop absolu. | Nuancé : la page tarifaire indique « Credit card or invoice » ; l'inscription sans carte n'est pas une garantie formelle de 0 $. |
| Conclusion « risque de facture automatique nul » | Non garanti par les sources officielles. | Remplacé par « non confirmé » + conditions de maîtrise (plafonds vérifiés, Event Notifications désactivées, aucune carte). |
| Contrôles « Class D ≤ 2 000/jour » | Budget de lecture sans objet. | Remplacé par Event Notifications désactivées (Class D = 0 attendue) et budgets stockage/egress. |

### 7.2 Plafonds financiers — ce que la documentation confirme réellement

- **Catégories de plafonds** : la documentation officielle indique que des plafonds de données peuvent être définis pour le **stockage** et les **transactions Class A, B et C** ; **les plafonds ne peuvent pas être définis pour Class D**. L'introduction mentionne aussi les téléchargements, et la documentation API expose `403 download_cap_exceeded`, ce qui implique une limite de téléchargement ; les catégories exactes proposées dans la console restent à vérifier.
- **Comportement à l'atteinte** : les erreurs API documentées (`403 transaction_cap_exceeded`, `403 download_cap_exceeded`, erreur de plafond de stockage) indiquent un **blocage des requêtes concernées**, pas seulement une limitation de facturation. Compteurs réinitialisés chaque jour à 12:00 AM GMT ; une modification de plafond peut prendre jusqu'à 10 minutes.
- **Sans plafonds** : la documentation indique que l'usage du compte est illimité et que des **charges illimitées peuvent s'accumuler**.
- **Sans moyen de paiement** : l'inscription indique « No credit card required » ; la page tarifaire mentionne « Credit card or invoice ». La documentation consultée **ne spécifie pas explicitement** si un compte sans carte peut accumuler des charges impayées ou est bloqué avant. Les Conditions d'utilisation prévoient que, pour les services à l'usage comme B2, les frais continuent de s'accumuler tant que les données ne sont pas supprimées et le compte fermé, et que Backblaze peut suspendre/terminer le compte et supprimer les données en cas de non-paiement.
- **Conclusion sur la garantie 0 $** : **aucune garantie officielle de coût 0 $ absolu** n'est confirmée par la documentation consultée. Les plafonds réduisent fortement le risque de dépassement facturé, mais ne constituent pas une garantie contractuelle.

### 7.3 Capacité corrigée (stockage ≠ téléchargement)

- Stockage gratuit : **10 Go max** (tous objets, versions, variantes, vignettes, segments HLS).
- Egress gratuit mensuel = **3 × stockage moyen mensuel** : 2 Go → **6 Go/mois** ; 5 Go → **15 Go/mois** ; 10 Go → **30 Go/mois**. La moyenne est calculée sur les octets-heures du cycle ; un stockage moyen de 10 Go sur tout le mois est requis pour 30 Go.
- Hypothèses (unités décimales, 1 Go = 1 000 Mo) : 720p 1 500 kbit/s = 5,625 Mo pour 30 s ; 480p 800 kbit/s = 3,0 Mo pour 30 s.
- Vues théoriques/mois (sans cache, vignettes ni surcoût HLS) :

| Stockage moyen | Egress gratuit/mois | Vues 720p 30 s | Vues 480p 30 s |
|---:|---:|---:|---:|
| 2 Go | 6 Go | ~1 066 | ~2 000 |
| 5 Go | 15 Go | ~2 666 | ~5 000 |
| 10 Go | 30 Go | ~5 333 | ~10 000 |

- Sources wger locales (~1,08 Go, non éligibles) : ~3,25 Go/mois → ~578 vues 720p ou ~1 083 vues 480p théoriques.
- HLS ajoute du stockage et de l'egress (octets), mais **pas de coût Class D par segment** ; les GET HLS sont Class B gratuites.

### 7.4 Points non vérifiés / ouverts

1. Comportement réel d'un dépassement de stockage > 10 Go sur un compte sans carte (refus d'upload, restriction, accumulation) — à confirmer en console sans ajouter de carte.
2. Catégories exactes de plafonds disponibles dans **Caps & Alerts** et présence d'un plafond de bande passante de téléchargement.
3. Traitement effectif d'un compte sans carte en cas de charges impayées (non explicitement spécifié).
4. Écart tarifaire : note de bas de page de la page transactions à 0,005 $/Go-mois contre 6,95 $/To-mois (~0,00695 $/Go-mois) sur la page tarifaire ; estimation conservative retenue.
5. Aucune ressource, clé, carte, upload ou réglage de compte n'a été créé ou modifié. Architecture et gate de droits inchangées (0 média autorisé).
