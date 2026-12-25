# Comparaison des fournisseurs de stockage cloud — LOT 2 (recommandation)

- Date de consultation des pages officielles : 24/12/2026
- Statut : **recommandation uniquement — aucun compte, bucket, paiement, clé ou upload n'a été créé.**
- Audit préalable : aucun fournisseur de stockage objet n'est configuré dans Sport Energy aujourd'hui (voir `LOT_0_PROJECT_AUDIT.md`). Le seul stockage média existant est local (`data/raw/videos`, environ 1,08 Go), exposé publiquement par Express sur `/media/videos`.

---

## 1. Besoin Sport Energy

- Bibliothèque d'exercices vidéo destinée à une application mobile Flutter (Android, test sur Infinix HOT 20).
- Vidéos courtes d'exercices (dizaines de secondes) + vignettes + variantes HLS 480p/720p + éventuels assets 3D.
- Bucket **privé par défaut**, livraison par **URLs signées à durée courte**, aucune clé de stockage dans l'application mobile.
- Backend FastAPI (Python) : intégration S3 compatible via `boto3`/SDK S3 et URLs présignées.
- Coût maîtrisé : le streaming vidéo peut générer beaucoup de sortie réseau; l'egress est donc un critère majeur.
- Évolutivité : commencer petit (quelques Go), pouvoir grandir sans changer d'API.
- Sécurité : IAM/clés scopées, chiffrement au repos, journalisation sans secrets, CORS contrôlé.

---

## 2. Fournisseurs évalués

### 2.1 Cloudflare R2

**Tarifs officiels consultés le 24/12/2026** (page tarifaire R2) :

- Stockage Standard : **0,015 $/Go-mois** (tarif affiché pour les abonnements existants / en cours; la page annonce un passage à **0,0185 $/Go-mois** pour les nouveaux abonnements pay-as-you-go souscrits à compter du **1er janvier 2027**, avec maintien de 0,015 $/Go-mois pour les abonnements existants jusqu'au **15 mars 2027** — à vérifier au moment de la souscription).
- Stockage Infrequent Access : **0,01 $/Go-mois**, avec minimum de facturation 30 jours et frais de récupération de **0,01 $/Go**.
- **Egress (sortie réseau) : gratuit** (pas de frais de bande passante).
- Opérations : Class A **4,50 $/million**; Class B **0,36 $/million**.
- Palier gratuit mensuel : **10 Go-mois** de stockage Standard, **1 million** d'opérations Class A, **10 millions** d'opérations Class B.
- API **compatible S3**; URLs présignées générées avec un client S3 (`boto3` compatible); bande passante par défaut jusqu'à 100 Gbps en upload/download (selon la page consultée).
- Sécurité : buckets privés, politiques d'accès, paires de clés API, URLs présignées avec expiration; compatible avec CORS pour lecture mobile.

**Avantages** : egress gratuit, pas de surprise sur le streaming, API S3 standard, palier gratuit utile au démarrage, intégration directe FastAPI/boto3.
**Points d'attention** : vérifier la disponibilité et la latence depuis la Tunisie/zone utilisateur; structure de facturation des opérations à surveiller si beaucoup de petits segments HLS; le prix du stockage augmente pour les nouvelles souscriptions à partir de 2027 (impact faible au volume initial).

### 2.2 Backblaze B2

**Tarifs officiels consultés le 24/12/2026** :

- Stockage : **6,95 $/To-mois**, soit environ **0,00695 $/Go-mois** (facturation au To).
- Premier **10 Go** gratuits.
- Egress : gratuit jusqu'à **3 × la moyenne mensuelle de stockage**; au-delà, **0,01 $/Go**; la page mentionne aussi des accords de sortie gratuite via des partenaires CDN/compute (à vérifier selon le partenaire choisi).
- API **compatible S3**; appels API non facturés selon la page consultée.

**Avantages** : stockage très bon marché; egress généreux pour un petit catalogue; S3 compatible.
**Points d'attention** : si le trafic vidéo dépasse 3 × le stockage mensuel moyen, l'egress devient payant; le modèle est moins simple à prévoir qu'un egress illimité gratuit; il faut vérifier les conditions de sortie via CDN si l'audience augmente.

### 2.3 AWS S3 (+ éventuellement CloudFront)

**Constats de la page tarifaire AWS consultée le 24/12/2026** :

- La tarification du stockage S3 dépend de la **région**, de la **classe de stockage** et des **paliers de volume**; la page consultée n'a pas exposé de tarif Standard unique exploitable de façon fiable. Il faut utiliser l'AWS Pricing Calculator au moment du choix.
- Exemple officiel de transfert sortant Internet depuis S3 Europe (Irlande) : **0,09 $/Go**.
- Des frais de requêtes et de gestion s'ajoutent; CloudFront est un service de diffusion distinct avec sa propre tarification.

**Avantages** : écosystème très complet (IAM, politiques de bucket, classes de stockage, réplication, CloudFront, conformité), API S3 de référence, nombreuses régions.
**Points d'attention** : **egress coûteux** pour de la vidéo mobile; configuration et gouvernance plus complexes; coût total supérieur pour un petit projet à trafic vidéo. AWS S3 Standard est généralement de l'ordre de quelques centimes par Go-mois selon la région (ordre de grandeur public indicatif, non retenu comme chiffre vérifié ici); l'egress reste le facteur dominant.

### 2.4 MinIO (auto-hébergé, S3 compatible)

- Logiciel S3 compatible, gratuit en licence open source, utilisable en local pour le développement/tests.
- Non recommandé comme stockage de production mobile sans équipe d'exploitation : il faut gérer serveur, disques, sauvegardes, TLS, disponibilité, bande passante et sécurité.
- Utile pour un environnement de test local ou une preuve de concept avant provisionnement cloud.

---

## 3. Tableau comparatif

| Critère | Cloudflare R2 | Backblaze B2 | AWS S3 | MinIO auto-hébergé |
|---|---|---|---|---|
| Stockage | 0,015 $/Go-mois (0,0185 $ pour nouveaux abonnements ≥ 01/01/2027; vérifier) | ~0,00695 $/Go-mois (6,95 $/To-mois) | Variable région/classe/palier (calculateur AWS) | Coût matériel/ops |
| Egress Internet | **Gratuit** | Gratuit jusqu'à 3× stockage moyen, puis 0,01 $/Go | **0,09 $/Go** exemple Europe Irlande | Coût bande passante serveur |
| Palier gratuit | 10 Go-mois stockage, 1 M Class A, 10 M Class B | 10 Go stockage | Selon compte/offres | Non |
| API S3 | Oui | Oui | Oui (référence) | Oui |
| URLs présignées | Oui (client S3) | Oui | Oui | Oui |
| Bucket privé | Oui | Oui | Oui | Oui (à configurer) |
| CDN | Egress R2 gratuit; CDN Cloudflare possible | Partenaires CDN possibles | CloudFront (payant) | À construire |
| Intégration FastAPI | Excellente (`boto3`, endpoint S3) | Excellente (`boto3`, endpoint S3) | Excellente | Bonne |
| Intégration Flutter | Lecture HLS via HTTPS signé, sans SDK stockage côté client | Idem | Idem | Idem |
| Scalabilité | Très bonne | Très bonne | Très bonne | Limitée par l'exploitation |
| Complexité opérationnelle | Faible | Faible | Moyenne à élevée | Très élevée |
| Sécurité | Bucket privé, clés API, presigned URLs | Bucket privé, clés applicatives, presigned URLs | IAM très riche | À administrer |

---

## 4. Exemple de coût indicatif (hypothèse)

Hypothèse purement illustrative : **100 Go stockés** et **1 To (1 000 Go) de sortie réseau par mois**, hors frais de requêtes, taxes, réplication, CDN et minimums de facturation.

| Fournisseur | Stockage mensuel | Egress mensuel | Total approximatif |
|---|---:|---:|---:|
| Cloudflare R2 Standard | 100 × 0,015 = 1,50 $ (ou 1,85 $ après changement tarifaire) | 0 $ | **~1,50–1,85 $** |
| Backblaze B2 | 100 × 0,00695 ≈ 0,70 $ | Franchise 3 × 100 = 300 Go; 700 Go × 0,01 = 7,00 $ | **~7,70 $** |
| AWS S3 (exemple Europe Irlande) | variable, non chiffré ici | 1 000 × 0,09 = 90,00 $ | **> 90 $** + stockage + requêtes |

Avec un catalogue réel de vidéos courtes et des segments HLS, le volume d'egress sera le poste principal : l'écart se creuse rapidement en faveur de R2.

---

## 5. Recommandation

### 5.1 Choix recommandé : Cloudflare R2 Standard

1. **Egress gratuit** : adapté au streaming vidéo mobile et aux segments HLS, sans coût variable de bande passante.
2. **Compatibilité S3** : FastAPI peut utiliser un client S3 standard pour l'upload et la génération d'URLs présignées; aucune dépendance propriétaire côté Flutter (simple HTTPS/HLS).
3. **Bucket privé + URLs présignées** : répond à l'exigence de sécurité sans exposer de clés dans l'APK.
4. **Palier gratuit** : permet de démarrer avec les volumes actuels (1,08 Go de sources + dérivés) sans coût de stockage significatif.
5. **Simplicité opérationnelle** : pas de serveur à administrer, scalabilité managée.

### 5.2 Alternative de repli : Backblaze B2

- Si le stockage doit être minimisé au maximum et que l'egress reste sous 3× le stockage moyen, B2 est moins cher au Go.
- À envisager si R2 n'est pas disponible pour le compte ou si un partenaire CDN B2 est déjà utilisé.

### 5.3 Option non retenue à ce stade

- **AWS S3 seul** : fonctionnellement adapté, mais l'egress à 0,09 $/Go rend le streaming mobile sensiblement plus coûteux; à réévaluer si des contraintes d'entreprise (région, IAM, conformité) l'imposent.
- **MinIO** : réservé au développement local et aux tests, pas à la production mobile.

### 5.4 Paramètres de sécurité recommandés (à implémenter après approbation)

- Bucket **strictement privé**; aucun accès public direct.
- URLs présignées de courte durée (par exemple 5 à 15 minutes, valeur configurable) pour master playlist, playlists de variantes et segments HLS; expiration contrôlée par le backend.
- Identifiants stockés uniquement dans les variables d'environnement backend, par exemple :
  - `MEDIA_S3_ENDPOINT_URL`
  - `MEDIA_S3_REGION`
  - `MEDIA_S3_BUCKET`
  - `MEDIA_S3_ACCESS_KEY_ID`
  - `MEDIA_S3_SECRET_ACCESS_KEY`
  - `MEDIA_SIGNED_URL_TTL_SECONDS`
- **Aucune** de ces valeurs dans Flutter, Git, les logs ou une réponse API publique.
- Clés dédiées au bucket média avec privilèges minimaux; rotation prévue; journalisation sans secret.
- CORS restrictif sur le bucket pour les origines nécessaires; chiffrement au repos; validation MIME/taille/checksum côté backend avant upload.

---

## 6. Sources officielles consultées

- Cloudflare R2 — tarification : https://developers.cloudflare.com/r2/pricing/ (consultée le 24/12/2026)
- Backblaze B2 — tarification : https://www.backblaze.com/cloud-storage/pricing (consultée le 24/12/2026)
- AWS S3 — tarification : https://aws.amazon.com/s3/pricing/ (consultée le 24/12/2026; la page est dynamique et n'a pas permis d'extraire proprement un tarif S3 Standard unique)

> Les prix évoluent. Toute décision de souscription devra être revalidée sur les pages officielles et avec l'utilisateur. Aucun compte, bucket, paiement ou upload n'a été effectué.
