# Proposition de configuration des plafonds B2 et des clés restreintes

- Date : **24/12/2026**
- Statut : **PROPOSITION — AUCUNE MODIFICATION APPLIQUÉE**. Aucun plafond, aucune alerte, aucun bucket, aucune clé n'a été créé, modifié ou supprimé.
- Objectif : rester dans le palier gratuit B2 (10 Go de stockage, Class A/B/C gratuites selon la documentation tarifaire, egress gratuit jusqu'à 3× le stockage moyen mensuel), **sans moyen de paiement**.

> Avertissement : les plafonds B2 sont des limites de **dépense par jour** et les alertes sont des **notifications** (75 %/100 %), pas des garanties de coût 0 $. La documentation officielle précise que sans plafonds l'usage est illimité et que des charges illimitées peuvent s'accumuler. **Ne jamais ajouter de moyen de paiement pour « débloquer » un test.**

---

## 1. Comportement réel des plafonds B2 (vérifié dans la documentation officielle)

| Élément | Fait documenté | Conséquence opérationnelle |
|---|---|---|
| Catégories plafonnables | Stockage et transactions **Class A, B, C** | Class D **ne peut pas** être plafonnée |
| Unité des plafonds | Montant en **dollars par jour** (`Edit Caps` → décocher `No Cap` → montant → `Update Caps`) | Un plafond à `$0.00` limite la dépense quotidienne à 0 $ ; les allocations gratuites restent utilisables selon la console |
| Stockage | 10 Go gratuits ; au-delà facturation à l'octet-heure (~6,95 $/To-mois, soit ~0,00695 $/Go-mois ; une note de la page transactions mentionne 0,005 $/Go-mois — écart conservé prudemment) | Dépassement = risque de blocage ou de facturation si carte ajoutée |
| Class A | Uploads/écritures (`PutObject`, `UploadPart`, `DeleteObject`…), gratuites | Risque = abus/volume d'écritures et croissance du stockage, pas coût de transaction |
| Class B | Téléchargements/lectures (`GetObject`, `HeadObject`, requêtes `Range`, GET HLS), gratuites | Chaque lecture/plage compte comme transaction Class B ; plafond quotidien bloquant possible |
| Class C | Listings/gestion (`ListObjectsV2`, `b2_authorize_account`, gestion clés/buckets, `CopyObject`…), gratuites | Les appels de gestion/listing excessifs peuvent être bloqués |
| Class D | **Event Notifications / outbound calls uniquement**. 2 500/jour gratuites puis 0,004 $/10 000. **Non plafonnable** | Laisser les Event Notifications **désactivées** → Class D = 0 attendue |
| À l'atteinte d'un plafond | Requêtes bloquées avec **403** : `cap_exceeded` (upload), `download_cap_exceeded` / `transaction_cap_exceeded` (download), `transaction_cap_exceeded` (autorisation de téléchargement) | C'est un **blocage dur** pour l'opération concernée, pas une simple alerte |
| Alertes | Déclenchées à **75 %** et **100 %** du plafond | Notification e-mail seulement ; ne bloque rien |
| Réinitialisation | Compteurs réinitialisés chaque jour à **12:00 AM GMT** | Un plafond journalier peut bloquer une journée puis se libérer le lendemain |
| Propagation | Jusqu'à **10 minutes** après modification | Attendre avant de tester |
| Sans plafond | Usage illimité, charges illimitées possibles | Ne jamais laisser `No Cap` sur un compte cible 0 $ |
| Garantie 0 $ | **Aucune garantie officielle de coût 0 $ absolu** | Maintenir plafonds + absence de carte + surveillance |

### 1.1 Ce qui peut encore générer des charges malgré les plafonds

- **Class D** si des Event Notifications sont activées (non plafonnable).
- **Stockage** au-delà de l'allocation gratuite si un moyen de paiement est ajouté ou si le comportement du compte sans carte évolue.
- **Egress** au-delà de 3× le stockage moyen mensuel (facturé 0,01 $/Go si carte ou solde facturable).
- **Plafonds en dollars** : un plafond positif autorise explicitement une dépense jusqu'à ce montant ; seul un plafond à `$0.00` vise une dépense nulle.
- **Retards de propagation** : jusqu'à 10 minutes entre modification et application.
- **Facturation d'un compte sans carte** : non explicitement spécifiée dans la documentation consultée ; les Conditions prévoient l'accumulation des frais d'usage jusqu'à suppression/clôture. Ne pas affirmer que le risque facture est nul.

---

## 2. Valeurs actuellement affichées (24/12/2026, non modifiées)

| Ressource | Aujourd'hui | Limite affichée | Alerte |
|---|---:|---:|---|
| Stockage | `$0.00 (0 bytes)` | `$0.00 (10 Go)` | 75 %/100 %, e-mail configuré |
| Bande passante de téléchargement | `$0.00 (0 bytes)` | `$0.00 (1 Go)` | 75 %/100 %, e-mail configuré |
| Class B | 0 | 2 500 maximum/jour | 75 %/100 %, e-mail configuré |
| Class C | 3 | 2 500 maximum/jour | 75 %/100 %, e-mail configuré |
| Class A | Non affichée | Non affichée | — |
| Class D | Non activée | Non plafonnable | — |

> La console affiche les transactions Class B/C en nombre maximum par jour, tandis que la documentation décrit des plafonds en dollars pour Class A/B/C. Vérifier la vue exacte de la console au moment de l'application ; ne pas présumer d'une unité.

---

## 3. Configuration recommandée des plafonds (proposition)

Cible : **budget 0 $ strict, pas de moyen de paiement**, catalogue initialement vide, uploads administrateur rares. Les valeurs ci-dessous doivent être **validées par l'utilisateur** avant d'être saisies dans `Caps & Alerts`. Aucun changement n'est appliqué dans ce lot.

| Ressource | Limite recommandée | Raison | Risque / conséquence si atteinte |
|---|---|---|---|
| **Stockage** | **`$0.00` / jour** (allocation gratuite affichée : 10 Go) **+ budget applicatif 8 Go** | Protection du palier gratuit ; marge de 2 Go pour versions/vignettes/métadonnées | Uploads/objets au-delà de la limite bloqués (`403 cap_exceeded` selon l'opération) ; ne pas ajouter de carte pour contourner |
| **Class A** | **`$0.00` / jour** si la console permet de définir un plafond Class A ; sinon laisser upload désactivé (`MEDIA_UPLOAD_ENABLED=false`) et n'autoriser que les uploads admin après validation | Protéger contre des écritures massives/abus ; les uploads sont rares et gratuits | Transactions d'écriture bloquées ; aucun impact lecture. Vérifier la présence de cette catégorie dans `Edit Caps` |
| **Class B** | **2 500 transactions / jour** (conserver la limite affichée) **+ plafond `$0.00` / jour si proposé** | Protège contre les rafales de lectures/Range ; la lecture reste gratuite sous la limite | Lectures bloquées (`403 transaction_cap_exceeded` / `download_cap_exceeded`) jusqu'au reset GMT ; le cache Flutter limite les appels répétés |
| **Class C** | **2 500 transactions / jour** (conserver) **+ plafond `$0.00` / jour si proposé** | Listing/gestion peu fréquents ; éviter les boucles de synchronisation | Gestion/listings bloqués ; les lectures déjà signées peuvent échouer si renouvellement requis |
| **Bande passante de téléchargement** | **`$0.00` / jour** (allocation affichée : 1 Go) **+ budget applicatif 10 Go/mois** | Protection egress ; cohérent avec le plafond affiché et le budget 0 $ | Téléchargements bloqués (`403 download_cap_exceeded`) après le quota journalier ; l'app doit servir le cache et afficher un message honnête |
| **Class D** | **Désactivée** (Event Notifications **off** ; **aucun plafond possible**) | Éviter toute facturation Class D et tout webhook sortant | Si activée un jour : 2 500/jour gratuites puis facturation non plafonnable → risque de charges illimitées |

### 3.1 Alertes recommandées

- Conserver les alertes e-mail **75 %** et **100 %** pour toutes les catégories plafonnées (stockage, download, Class A/B/C).
- Ajouter une surveillance applicative (`GET /api/media/admin/quota` futur) avec seuils d'alerte : stockage applicatif > 6 Go (75 % du budget 8 Go), egress mensuel > 7,5 Go (75 % du budget 10 Go), taux d'erreurs 403 B2 > 1 %.
- Ne pas se reposer uniquement sur les alertes : elles ne bloquent pas.

### 3.2 Procédure d'application future (après approbation uniquement)

1. Confirmer l'absence de moyen de paiement et l'absence de bucket/clé.
2. Ouvrir `Caps & Alerts` → `Edit Caps`.
3. Pour chaque catégorie : décocher `No Cap` si nécessaire, saisir le montant `$0.00` (ou vérifier la limite 2 500/jour pour Class B/C) et conserver les alertes.
4. Cliquer `Update Caps`, attendre **10 minutes**.
5. Vérifier les valeurs affichées et l'absence de `No Cap`.
6. Vérifier que les Event Notifications restent désactivées (Class D = 0).
7. Tester en lecture seule avec un petit objet de test **autorisé** uniquement après création du bucket/clé ; ne jamais tester les plafonds sur des données de production.

---

## 4. Conception future des clés applicatives restreintes (non créées)

> **Aucune clé n'est créée dans ce lot.** La Master Application Key visible ne doit jamais être utilisée.

### 4.1 Principe : séparer lecture runtime et écriture admin

| Clé | Usage | Portée | Capacités minimales proposées | Expiration / rotation |
|---|---|---|---|---|
| **Clé lecture runtime** | FastAPI, lecture/streaming des objets du bucket | Bucket unique `sport-energy-media` ; préfixe `media/` uniquement (si disponible à la création) | `readFiles` (nécessaire pour `GetObject`/`HeadObject`) ; **pas** `writeFiles`, **pas** `deleteFiles`, **pas** `shareFiles` si FastAPI proxifie le flux ; `listFiles` uniquement si un listing de réconciliation est réellement nécessaire | Rotation planifiée (ex. 90 jours) ou immédiate en cas d'incident ; créer nouvelle clé → déployer → vérifier → révoquer l'ancienne |
| **Clé écriture admin** | Outil/script d'administration hors runtime public, upload contrôlé | Bucket unique ; préfixe autorisé `media/exercises/` (ou `media/`) | `writeFiles`, `readFiles` (vérification/head), `listFiles` si nécessaire ; **pas** `deleteFiles` par défaut | Utilisée uniquement lors des uploads approuvés ; rotation après opération ou selon politique ; stockée séparément |
| **Clé suppression (optionnelle)** | Suppression d'objets/versions obsolètes | Bucket unique ; préfixe strict | `deleteFiles`, `listFiles` si nécessaire | Créer seulement si une procédure de suppression approuvée existe ; jamais dans le runtime de lecture |
| **Master Application Key** | Aucun usage applicatif | Compte entier | Toutes | Ne jamais lire/intégrer ; idéalement ne pas l'utiliser du tout |

**Pourquoi séparer lecture et écriture ?** Une compromission du chemin de lecture (le plus exposé) ne permet ni d'écraser des objets, ni de supprimer des médias, ni de consommer le stockage. La clé d'écriture n'est chargée que par l'outil d'administration, pas par le service public.

### 4.2 Restrictions obligatoires

- **Bucket** : clé limitée au seul bucket privé `sport-energy-media` (jamais tous les buckets).
- **Préfixe d'objets** : utiliser la restriction de préfixe de clé B2 (`media/` pour la lecture, `media/exercises/` pour l'écriture) si disponible dans la console/API ; sinon, générer les clés côté serveur et interdire toute clé client.
- **Bucket privé** : `allPrivate` obligatoire ; aucun accès public, aucun domaine public, aucun listing public.
- **Event Notifications** : désactivées ; aucune capability de notification accordée sans décision séparée.
- **Pas de clé dans Flutter** : Flutter ne reçoit jamais de clé, de bucket, d'endpoint B2 ni d'URL B2 directe signée contenant un identifiant de clé.
- **Pas de clé dans MongoDB** : les métadonnées ne contiennent que `storage_provider` et `storage_key`, jamais de secret.
- **Expiration** : si la console/API B2 permet une expiration de clé, l'utiliser (ex. 90 jours) ; sinon rotation manuelle planifiée. Ne pas mettre d'expiration sur la Master key comme substitut à une clé restreinte.
- **Stockage des secrets** : backend uniquement dans `server/.env` non versionné ou gestionnaire de secrets ; permissions minimales ; jamais dans Git, logs, APK, réponses API, captures ou tickets.
- **Redaction** : les logs ne doivent jamais contenir `Authorization`, secret de clé, `X-Amz-Signature`, `X-Amz-Credential`, jeton de téléchargement B2, URL signée complète ni cookie.

### 4.3 Procédure de rotation / révocation

1. **Création** : après approbation, créer la nouvelle clé restreinte (bucket + préfixe + capacités minimales) ; ne jamais réutiliser la Master key.
2. **Déploiement** : injecter le secret dans le backend via variable d'environnement; redémarrer le service; vérifier un appel de lecture autorisé et un appel d'écriture refusé avec la clé lecture.
3. **Vérification** : contrôler les journaux (aucun secret), tester un objet de test autorisé, vérifier les plafonds et l'absence de Class D.
4. **Révocation** : supprimer l'ancienne clé dans la console B2 ; confirmer qu'elle est refusée (`401 unauthorized`).
5. **Incident** : révoquer immédiatement la clé compromise, créer une remplaçante, vérifier l'absence d'activité anormale et documenter sans reproduire le secret.
6. **Suppression** : séparer la clé de suppression du runtime ; ne l'activer que pendant une opération approuvée, puis la révoquer.

---

## 5. Contrôles avant tout upload futur

- [ ] Approbation explicite de l'utilisateur pour les plafonds, le bucket, les clés et le code.
- [ ] Absence de moyen de paiement confirmée.
- [ ] Plafonds `Caps & Alerts` relus et vérifiés (aucun `No Cap` sur les catégories protégées ; Class D désactivée).
- [ ] Bucket privé créé, aucun accès public, aucune Event Notification.
- [ ] Clés restreintes créées avec moindre privilège ; Master key non utilisée.
- [ ] Gate de droits : **0 média autorisé aujourd'hui** → aucun upload tant que `rights_status == authorized_for_reuse` et `production_approved == true` avec preuve ne sont pas validés.
- [ ] Budgets backend actifs : stockage ≤ 8 Go, egress ≤ 10 Go/mois, upload max borné, TTL playback court.
- [ ] Journalisation sans secret et test de redaction.

---

## 6. Conclusion

**LOT 2: AUDIT COMPLETE / APPROVAL REQUIRED**

Configuration recommandée : plafonds quotidiens à `$0.00` pour stockage, download, Class A (si disponible), conserver 2 500/jour pour Class B/C, laisser Event Notifications désactivées, et séparer clés lecture/écriture restreintes au bucket privé. **Aucune de ces modifications n'a été appliquée.**
