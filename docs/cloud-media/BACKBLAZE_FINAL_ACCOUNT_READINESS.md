# Backblaze B2 — Activation effectuée et vérifications post-activation

- Date : **24/12/2026**
- Session : navigateur déjà authentifié sur `https://secure.backblaze.com/`
- Autorisation reçue : activation explicite de **Backblaze B2 Cloud Storage** uniquement, sans moyen de paiement, sans abonnement payant et sans création de ressource.
- Résultat : **B2 Cloud Storage activé** ; aucun moyen de paiement ajouté ; aucun bucket créé ; aucune clé applicative restreinte générée ; aucun upload ; aucune modification de code applicatif, de MongoDB ou de facturation.
- Aucun mot de passe, cookie, jeton de session, secret de clé API ou donnée de carte n'est reproduit dans ce rapport.

---

## 1. Verdict post-activation

# `BACKBLAZE B2 ACTIVATED — FREE TIER, NO PAYMENT METHOD, NO BUCKET`

**L'activation gratuite de B2 Cloud Storage est réalisée. Le compte n'est pas encore configuré pour un upload média : aucun bucket, aucune clé applicative restreinte et aucun média autorisé.**

---

## 2. État avant activation (rappel vérifié)

| Vérification | Constat avant activation |
|---|---|
| Compte authentifié | Oui — `kossayboubaker45`, e-mail vérifié, 2FA activée |
| B2 Cloud Storage dans Enabled Products | Présent mais **décoché** |
| Section B2 dans la navigation | Absente |
| Page B2 buckets | Interface non active |
| Moyen de paiement affiché | Aucun |
| Paiements 2026 | Aucun |
| Configuration de facturation B2 | Inexistante |

---

## 3. Activation réalisée

### 3.1 Actions effectuées

1. Ouverture de `https://secure.backblaze.com/account_settings.htm` dans la session authentifiée existante.
2. Vérification de la case `Stockage cloud B2` (`#enabledB2CloudStorageId`) : décochée, active.
3. Clic sur la case B2 pour ouvrir la confirmation.
4. Revue de la modale `#b2EnableModal` :
   - titre : `Terms and Conditions` ;
   - texte : `By enabling B2 Cloud Storage you are agreeing to our Terms and Conditions` ;
   - lien : `https://www.backblaze.com/company/terms.html` ;
   - bouton de confirmation : `OK`.
5. Vérification de l'absence de tout champ de paiement, de checkout ou d'abonnement dans la modale : **aucun champ `input`, `select` ou `textarea` présent**.
6. Revue des Backblaze Terms of Service (version en vigueur au 16/04/2026), notamment les clauses sur les services facturés à l'usage : les frais B2 peuvent s'accumuler selon l'usage jusqu'à suppression des données et fermeture du compte. Aucun engagement payant n'est demandé dans l'écran d'activation.
7. Clic sur le bouton `OK` pour confirmer l'activation, conformément à l'autorisation reçue.

### 3.2 Absence de paiement lors du flux

| Élément | Constat |
|---|---|
| Champ de carte bancaire dans la modale | **Aucun** |
| Écran de checkout ou de paiement | **Aucun** |
| Confirmation d'abonnement payant | **Aucune** |
| Moyen de paiement demandé pour activer | **Non** |
| Ajout ou modification de moyen de paiement | **Aucun** |
| Modification des réglages de facturation | **Aucune** |

---

## 4. Vérifications après activation

| Vérification | Résultat constaté |
|---|---|
| B2 apparaît dans la navigation | **Oui** — section `B2 Cloud Storage` avec `Buckets`, `Browse Files`, `Snapshots`, `Application Keys`, `Reports`, `Caps & Alerts`, `Fireball Cloud Replication` |
| Case B2 dans My Settings | **Cochée** (`enabledB2CloudStorageId` = `true`) |
| Dashboard B2 accessible | **Oui** — `https://secure.backblaze.com/b2_buckets.htm`, titre `B2 Cloud Storage Buckets` |
| Bucket existant / créé automatiquement | **Aucun** — la page n'affiche aucun bucket, uniquement l'action `Créer un Bucket` |
| Espace de stockage affiché | **10 Go** affichés dans Caps & Alerts ; Reports indique `0 Go` stocké |
| Téléchargements / usage | Reports : `0 Go` téléchargés ; `1` transaction Class C (liste des buckets) |
| Moyen de paiement ajouté | **Non** — page Billing sans moyen de paiement affiché, onglet `Stockage cloud B2` présent, action `Acheter`, aucun paiement 2026 |
| Abonnement payant activé | **Aucun visible** |
| Clé applicative restreinte créée | **Aucune** — aucune action de création effectuée |
| Bucket / objet / upload | **Aucun** |
| Modification Flutter / FastAPI / MongoDB | **Aucune** |

### 4.1 Écran Caps & Alerts constaté (sans modification)

Valeurs affichées par défaut dans la console au 24/12/2026 :

| Catégorie | Affichage constaté |
|---|---|
| Stockage | Aujourd'hui : `$0.00 (0 bytes)` ; limite affichée : `$0.00 (10 Go)` |
| Bande passante de téléchargement | Aujourd'hui : `$0.00 (0 bytes)` ; limite affichée : `$0.00 (1 Go)` |
| Transactions Class B | `0` / `2,500 maximum par jour` |
| Transactions Class C | `1` / `2,500 maximum par jour` |

- Aucun réglage de plafond ou d'alerte n'a été modifié dans cette étape.
- Les plafonds devront être revus et configurés explicitement avant tout upload média, conformément au budget 0 $.
- Les Event Notifications ne doivent pas être activées sans décision séparée (Class D non plafonnable).

---

## 5. Changement observé à signaler

### Master Application Key par défaut

Après activation, la page `Application Keys` affiche désormais une **Master Application Key** par défaut du compte (identifiant non reproduit dans ce rapport).

- Aucune action de génération de clé n'a été effectuée par l'agent.
- Aucune clé applicative restreinte n'a été créée.
- Le secret de cette clé n'a pas été lu, copié ou affiché.
- Cette clé maître ne doit pas être intégrée dans Flutter ni utilisée pour le pipeline média ; une clé restreinte au futur bucket devra être créée uniquement après approbation explicite.

C'est le seul changement inattendu observé en dehors de l'activation elle-même et de l'apparition de la navigation B2.

---

## 6. Actions réalisées et non réalisées

**Réalisé :**

- activation de B2 Cloud Storage après acceptation des Terms and Conditions ;
- vérification post-activation de la navigation, du dashboard, de Reports, de Caps & Alerts, de Billing et d'Application Keys ;
- mise à jour du présent rapport.

**Non réalisé volontairement :**

- aucun ajout ou modification de moyen de paiement ;
- aucun abonnement ou achat ;
- aucune modification de facturation ;
- aucune création de bucket ;
- aucune génération de clé applicative ;
- aucun upload de fichier ;
- aucune lecture ou reproduction de secret, cookie, jeton ou clé ;
- aucune modification du code applicatif, de Flutter, de FastAPI ou de MongoDB.

---

## 7. Prochaines étapes (après approbation explicite uniquement)

1. Attendre l'approbation de l'utilisateur avant de créer le bucket privé et les clés restreintes.
2. Configurer et vérifier les plafonds **Caps & Alerts** adaptés au budget 0 $ avant tout upload.
3. Créer le bucket privé et une clé limitée à ce bucket uniquement après nouvelle approbation.
4. Ne jamais exposer les clés B2 dans Flutter, Git, les logs ou les réponses API.
5. **N'uploader aucun média** tant que les droits ne sont pas documentés et validés (état actuel : **0 média autorisé**).

---

## 8. Sources officielles consultées (24/12/2026)

- How to Enable Backblaze B2 Cloud Storage on Your Account : https://www.backblaze.com/docs/cloud-storage-enable-backblaze-b2
- Backblaze B2 Pricing : https://www.backblaze.com/cloud-storage/pricing
- Backblaze B2 Sign Up : https://www.backblaze.com/sign-up/cloud-storage
- Understand Backblaze B2 Data Caps and Alerts : https://www.backblaze.com/docs/cloud-storage-data-caps-and-alerts
- Create and Manage Caps and Alerts : https://www.backblaze.com/docs/cloud-storage-create-and-manage-caps-and-alerts
- Native API Error Handling and Status Codes : https://www.backblaze.com/docs/cloud-storage-native-api-error-handling-and-status-codes
- Integration Checklist : https://www.backblaze.com/docs/cloud-storage-integration-checklist
- Backblaze Terms of Service : https://www.backblaze.com/company/terms.html
