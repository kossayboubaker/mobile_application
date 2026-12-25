# LOT 2 — Audit sécurité Backblaze B2 et contrôle des coûts

- Date de vérification : **24/12/2026**
- Périmètre : re-contrôle en lecture seule du compte Backblaze B2 (`kossayboubaker45`), de ses réglages de sécurité, de ses plafonds/alertes, de sa facturation, de ses buckets et de ses clés applicatives.
- Mode : **lecture seule via la session navigateur authentifiée**. Aucun bucket, aucune clé applicative restreinte, aucun upload, aucun téléchargement de média, aucun réglage de plafond/alerte, aucun moyen de paiement et aucune modification de code, MongoDB ou facturation n'ont été effectués.
- Rapport antérieur conservé : `docs/cloud-media/BACKBLAZE_FINAL_ACCOUNT_READINESS.md` (activation du 24/12/2026). Le présent document est un **re-contrôle** ; il ne remplace pas ce rapport.

> **Aucun secret n'est reproduit ici** : ni mot de passe, ni cookie, ni jeton de session, ni secret de clé, ni identifiant complet de clé maître.

---

## 1. Verdict

**Compte B2 actif, palier gratuit, 2FA active, aucune ressource de stockage ni clé restreinte créée, aucun moyen de paiement. Le compte n'est pas prêt pour un upload média tant que les plafonds, le bucket privé et les clés restreintes n'ont pas été configurés après approbation explicite.**

- **Aucun bucket** n'existe.
- **Aucune clé applicative restreinte** n'a été créée.
- Une **Master Application Key** par défaut est visible dans la console ; son secret n'a pas été lu. Elle ne doit jamais être utilisée dans Flutter, le pipeline ou une URL.
- **Aucun moyen de paiement** n'est enregistré ; aucun paiement 2026 visible ; aucun abonnement payant activé.
- **Aucun média n'est autorisé** : 0 upload, 0 téléchargement Pinterest, 0 fichier stocké.

---

## 2. État réel du compte vérifié le 24/12/2026

| Contrôle | Résultat constaté | Commentaire |
|---|---|---|
| B2 Cloud Storage | **Activé** (`enabledB2CloudStorageId` coché) | Navigation B2 visible dans la console |
| E-mail du compte | **Vérifié** | — |
| Authentification à deux facteurs (2FA) | **Activée** | Bon niveau de protection du compte |
| Moyen de paiement | **Aucun** | Page facturation B2 : invitation à indiquer un moyen de paiement ; aucun paiement 2026 |
| Abonnement payant | **Aucun visible** | Pas d'achat, pas de plan payant activé |
| Buckets | **0** | Page `B2 Cloud Storage Buckets` vide, seule l'action « Créer un Bucket » |
| Clés applicatives restreintes | **0** | Aucune création effectuée |
| Master Application Key | **Présente par défaut** | Capacités complètes, expiration « Never » ; secret non lu, non copié, non utilisé |
| Stockage utilisé | **0 Go** | Reports : moyenne stockée 0,0 Go |
| Téléchargements | **0 Go** | Reports : 0 Go téléchargés |
| Transactions observées | **3 transactions Class C** en décembre | Contre 1 Class C lors du rapport d'activation ; écart dû à la consultation de la console, à documenter sans le masquer |
| Plafonds/alertes | Valeurs par défaut affichées, **non modifiées** | Voir §3 et `BACKBLAZE_CAPS_CONFIGURATION_PROPOSAL.md` |
| Event Notifications (Class D) | **Aucune activation constatée** | À maintenir désactivées ; Class D non plafonnable |
| Partages publics / domaines publics | **Aucun** | Aucun bucket public, aucun lien public |
| Code applicatif / MongoDB | **Aucune modification** par ce lot | Aucun SDK B2/S3 dans `backend/requirements.txt` |

### 2.1 Écart documenté par rapport au rapport d'activation

Le rapport `BACKBLAZE_FINAL_ACCOUNT_READINESS.md` indiquait **1 transaction Class C** au moment de l'activation. Le présent re-contrôle en observe **3** (toutes Class C, opérations de listing/consultation). Cet écart est cohérent avec les consultations répétées de la console B2 et ne correspond à aucune opération d'écriture, d'upload ou de téléchargement de média.

---

## 3. Plafonds et alertes constatés (sans modification)

Valeurs affichées dans `Caps & Alerts` au 24/12/2026 :

| Catégorie | Aujourd'hui | Limite affichée | Alerte |
|---|---|---|---|
| Stockage | `$0.00 (0 bytes)` | `$0.00 (10 Go)` | E-mail configuré |
| Bande passante de téléchargement | `$0.00 (0 bytes)` | `$0.00 (1 Go)` | E-mail configuré |
| Transactions Class B | `0` | `2,500 maximum par jour` | E-mail configuré |
| Transactions Class C | `3` | `2,500 maximum par jour` | E-mail configuré |
| Transactions Class A | Non affichée dans la vue constatée | Non affichée | — |
| Class D | Non affichée / non plafonnable | — | — |

**Points importants :**

- Les plafonds de données B2 sont des **plafonds de dépense par jour** ; les catégories documentées sont **stockage** et **transactions Class A, B et C**. **Class D ne peut pas être plafonnée.**
- Les alertes se déclenchent à **75 % et 100 %** du plafond ; ce sont des **notifications**, pas des blocages.
- Les compteurs se réinitialisent chaque jour à **12:00 AM GMT**.
- Une modification de plafond peut prendre **jusqu'à 10 minutes**.
- Sans plafond configuré, l'usage est illimité et des **charges illimitées peuvent s'accumuler**.
- Les erreurs API documentées confirment un **blocage** au plafond : `403 cap_exceeded` (upload), `403 download_cap_exceeded` et `403 transaction_cap_exceeded` (download), `403 transaction_cap_exceeded` pour l'autorisation de téléchargement.
- **Aucune garantie officielle de coût 0 $ absolu** n'est fournie par la documentation : l'absence de moyen de paiement et les plafonds réduisent fortement le risque, mais ne constituent pas une garantie contractuelle.

---

## 4. Analyse de sécurité

### 4.1 Points forts constatés

| Contrôle | État | Évaluation |
|---|---|---|
| 2FA | Activée | Protection renforcée du compte |
| B2 privé par défaut | Aucun bucket public créé | Pas d'exposition publique accidentelle |
| Master key | Secret non lu, non intégré | À ne jamais utiliser dans l'application |
| Aucun moyen de paiement | Confirmé | Réduit le risque de facture automatique, sans garantir un coût 0 $ |
| Aucun upload | Confirmé | Aucun média non autorisé n'a été stocké |
| Aucune clé restreinte | Confirmé | À créer uniquement après approbation, avec moindre privilège |
| Event Notifications | Non activées | Class D attendue à zéro |

### 4.2 Risques et écarts à traiter avant tout upload

| Risque | Preuve / écart | Recommandation |
|---|---|---|
| Master key trop puissante | Clé maître par défaut visible, capacités complètes, expiration « Never » | Ne jamais l'utiliser dans FastAPI/Flutter/scripts ; créer des clés restreintes au bucket après approbation |
| Absence de bucket dédié | 0 bucket | Créer un bucket **unique privé** (`sport-energy-media`) après approbation |
| Absence de clés restreintes | 0 clé restreinte | Créer une clé lecture runtime et une clé écriture/admin séparées, limitées au bucket et au préfixe |
| Plafonds par défaut | Stockage 10 Go, download 1 Go/jour, Class B/C 2 500/jour ; Class A non affichée | Revue et validation explicite avant premier upload ; conserver des plafonds bloquants compatibles budget 0 $ |
| Class D non plafonnable | Event Notifications non activées | Maintenir désactivées ; jamais de webhook sortant sans décision séparée |
| Aucun plafond de dépense strict à 0 $ garanti | Docs officielles : sans plafonds, charges illimitées ; compte sans carte non spécifié | Maintenir l'absence de moyen de paiement, plafonner, surveiller la console, ne jamais ajouter de carte |
| Absence de journalisation/audit média | Aucun pipeline média | Prévoir audit applicatif sans secret, journalisation des accès et redaction des URLs/jetons |
| Droits média non vérifiés | 0 média autorisé (Pinterest et wger) | Gate de droits bloquant avant tout téléchargement/upload |
| Secret dans Git/APK/logs | Aucun secret intégré aujourd'hui | Variables d'environnement backend uniquement, `.gitignore`, jamais dans Flutter/Git/logs/réponses API |
| Rotation/incident | Aucune clé restreinte encore | Procédure de révocation immédiate et rotation planifiée à documenter |

### 4.3 Sécurité de l'application existante (rappel d'audit)

- `backend/app/config.py` ne contient actuellement **aucun champ B2/S3/bucket/clé**.
- `backend/requirements.txt` ne contient **pas `boto3`** ni SDK S3/B2.
- Aucun routeur média cloud, aucune URL signée, aucun pipeline d'upload/transcodage n'existe.
- `server/src/server.js` expose encore `/media/videos` en statique local (fallback de développement) ; à conserver sans régression, sans y placer de clé cloud.
- `backend/app/routers/athlete_cv.py` et `backend/app/cv/*` ne doivent pas être modifiés par le futur pipeline média.
- Les collections MongoDB existantes (`exercises`, `videos`, `feature_content`) ne contiennent aucun champ cloud structuré ; une nouvelle collection dédiée est proposée (`exercise_media`), sans modifier les collections existantes.

---

## 5. Conclusion LOT 2

**LOT 2: AUDIT COMPLETE / APPROVAL REQUIRED**

Le compte B2 est activé et protégé (2FA), sans moyen de paiement, sans bucket, sans clé restreinte et sans média. Les plafonds actuels sont des valeurs par défaut qui doivent être revus avant tout upload. Aucune ressource cloud, clé, facturation, MongoDB ou code n'a été modifié.

La proposition détaillée de plafonds et de clés restreintes se trouve dans `docs/cloud-media/BACKBLAZE_CAPS_CONFIGURATION_PROPOSAL.md`.

---

## 6. Sources officielles consultées le 24/12/2026

- https://www.backblaze.com/docs/cloud-storage-data-caps-and-alerts
- https://www.backblaze.com/docs/cloud-storage-create-and-manage-caps-and-alerts
- https://www.backblaze.com/cloud-storage/transaction-pricing
- https://www.backblaze.com/cloud-storage/pricing
- https://www.backblaze.com/docs/cloud-storage-native-api-error-handling-and-status-codes
- https://www.backblaze.com/docs/cloud-storage-integration-checklist
- https://www.backblaze.com/apidocs/b2-download-file-by-name
- https://www.backblaze.com/apidocs/b2-upload-file
- https://www.backblaze.com/apidocs/b2-get-download-authorization
- https://www.backblaze.com/company/terms.html
