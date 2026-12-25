# LOT 1 — Vérification des droits et classification média Pinterest

- Date : **24/12/2026**
- Périmètre : classification des **406 Pins** de l'inventaire Pinterest existant et des **120 clips wger locaux** déjà présents dans le projet.
- Mode : analyse documentaire et lecture seule. **Aucune collecte Pinterest, aucun accès aux Pins, aucun téléchargement, aucun upload, aucune écriture MongoDB, aucune création de ressource cloud.**
- Inventaire source : `C:/Users/kossa/AppData/Local/Temp/sport_energy_check/profile_cards_progress.json`.
- Livrable machine : `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json`.
- Statut global : **0 média autorisé pour le téléchargement, l'hébergement ou la réutilisation en production. Conservation en métadonnées uniquement pour les 406 Pins.**

---

## 1. Règle de vérification appliquée

Un Pin enregistré, une URL Pinterest publique, une vignette ou le nom d'un créateur ne constituent **pas** une preuve de droits. Aucune autorisation n'a été trouvée dans l'inventaire sauvegardé ni dans les registres existants pour les Pins Pinterest.

Preuves minimales requises avant tout changement de statut vers un usage autorisé :

- identité du titulaire des droits ;
- autorisation écrite ou licence couvrant explicitement le téléchargement, l'hébergement cloud, le transcodage éventuel, la diffusion et la réutilisation dans Sport Energy ;
- date d'autorisation et durée/expiration éventuelle ;
- usages autorisés et éventuelles obligations d'attribution ou de partage à l'identique ;
- preuve archivée et revue avant tout téléchargement ou upload.

Aucun contournement de l'authentification Pinterest, des DRM, des restrictions d'accès ou des protections de téléchargement n'a été effectué ou ne sera autorisé. Aucun téléchargeur tiers n'a été utilisé.

---

## 2. Statuts de droits Pinterest

Statuts autorisés par le référentiel : `pending_verification`, `permission_required`, `authorized_for_download`, `authorized_for_hosting`, `authorized_for_reuse`, `rejected`, `metadata_only`.

| Statut | Nombre | Motif |
|---|---:|---|
| `permission_required` | **279** | Candidat vidéo identifié par une durée affichée ; aucune autorisation documentée |
| `pending_verification` | **127** | Aucune durée affichée ; type média non confirmé et aucune autorisation documentée |
| `authorized_for_download` | **0** | Aucune preuve |
| `authorized_for_hosting` | **0** | Aucune preuve |
| `authorized_for_reuse` | **0** | Aucune preuve |
| `rejected` | **0** | Aucune demande de droits formelle engagée |
| `metadata_only` | **406** en mode de conservation | Toutes les références Pinterest sont conservées en métadonnées uniquement (`retentionMode: metadata_only`) |

Pour les 406 enregistrements :

- `rightsHolder` : `unknown` ;
- `authorizationEvidence` : `null` ;
- `authorizedUses` : `[]` ;
- `downloadAvailability` : `unknown_not_assessed_no_authorization` ;
- `downloadStatus` : `not_attempted` ;
- `importStatus` : `not_imported` ;
- `validationStatus` : `not_validated` ;
- `storageKey` : `null` ;
- `retentionMode` : `metadata_only`.

**Conséquence :** aucun média Pinterest ne peut entrer dans le pipeline de migration B2. Seules les métadonnées autorisées sont conservées.

---

## 3. Classification média des 406 Pins

### 3.1 Type média et durée

| Indicateur | Nombre |
|---|---:|
| `mediaType: video` avec durée affichée | **279** |
| `mediaType: unknown` sans durée affichée | **127** |
| Durée minimale | **4 s** |
| Durée maximale | **99 s** |
| Durée médiane | **30 s** |
| ≤ 15 s | **26** |
| 16–30 s | **121** |
| 31–60 s | **122** |
| > 60 s | **10** |

Une durée affichée est un indice de vidéo, **pas une preuve de téléchargement possible ni de droits**. Les 127 cartes sans durée restent `pending_verification` jusqu'à vérification visuelle éventuelle dans un lot autorisé.

### 3.2 Catégories d'exercice (heuristiques uniquement)

Les catégories sont dérivées du texte visible par mots-clés ; elles sont multi-étiquettes, non vérifiées visuellement et ne doivent pas être utilisées comme validation d'exercice.

| Catégorie heuristique | Cartes concernées |
|---|---:|
| `full_body` | 95 |
| `shoulders` | 69 |
| `back` | 68 |
| `chest` | 56 |
| `arms` | 46 |
| `legs` | 45 |
| `core` | 18 |
| `unclassified` | 151 |
| Indice de style `3d/animation/anatomie` (hors catégorie) | 56 |

- **255 / 406** cartes ont au moins une catégorie bucket heuristique ; **151 / 406** n'en ont aucune.
- Les comptages se chevauchent : un même Pin peut citer plusieurs groupes musculaires.
- Les catégories définitives et le mapping `exercises/{category}/{exercise_id}` restent à valider avant tout pipeline.

### 3.3 Qualité des métadonnées et limites

- Titre visible présent pour **406** cartes, mais le texte `aria` peut mélanger titre et description ; **0** description séparée vérifiée.
- **94** titres « Sans titre », **9** « Instagram », **4** « DEMIC ».
- **56** cartes seulement contiennent une mention de créateur/marque exploitable comme indice heuristique ; aucun créateur n'est vérifié.
- **4** cartes contiennent une URL mentionnée dans le texte visible ; aucune n'est confirmée comme URL source originale autorisée.
- Vignette disponible pour **403** cartes, absente pour **3** ; **399** URLs de vignette uniques.
- **3** groupes de vignettes partagées signalent un doublon visuel potentiel à contrôler ultérieurement ; aucune vidéo n'a été comparée.

---

## 4. Classification des 120 clips wger locaux (rappel de contrôle)

| Indicateur | Valeur |
|---|---:|
| Clips locaux existants | **120** |
| Octets cumulés | **1 082 624 067** |
| Licence déclarée | **CC-BY-SA 4.0** |
| Auteur déclaré | **Goulart** |
| Source | **wger.de** |
| SHA-256 uniques | **119** |
| Doublon SHA-256 | **1 paire** (`475_244.mp4` / `477_243.mp4`) |
| Éligibles au pipeline production cloud | **0** |
| Statut de droits | `authorized_for_download` (local existant uniquement) |

Ces clips ne proviennent pas de Pinterest. Ils ne sont **pas éligibles à l'hébergement cloud ou à la réutilisation production** tant que les droits à l'image des personnes filmées et les obligations ShareAlike des dérivés HLS ne sont pas validés. Ils ne seront pas uploadés vers B2 dans le cadre de ce lot.

---

## 5. Règles de décision pour la future migration

1. **Aucune migration automatique** : un média sans autorisation documentée reste en `metadata_only`.
2. Pour passer à `authorized_for_download`, une preuve couvrant le téléchargement doit être enregistrée.
3. Pour passer à `authorized_for_hosting`, l'autorisation doit couvrir le stockage cloud privé et la diffusion via URLs signées.
4. Pour passer à `authorized_for_reuse`, l'autorisation doit couvrir la réutilisation dans Sport Energy, y compris transcodage/derivés si nécessaire.
5. Toute demande ou réponse de droits doit être archivée avec date, titulaire, périmètre et expiration.
6. Aucun upload vers `exercises/{category}/{exercise_id}/video.mp4`, `thumbnails/{exercise_id}/thumbnail.jpg` ou `metadata/{exercise_id}.json` avant validation des trois niveaux requis (`download`, `hosting`, `reuse`) et approbation explicite.

---

## 6. Actions réalisées et non réalisées

**Réalisé :**

- classification des 406 Pins dans `PINTEREST_MIGRATION_INVENTORY.json` ;
- vérification de la cohérence avec l'inventaire sauvegardé et le catalogue existant ;
- rappel du statut des 120 clips wger locaux ;
- rédaction du présent rapport LOT 1.

**Non réalisé volontairement :**

- aucune demande de droits envoyée ;
- aucune collecte Pinterest, aucun accès aux Pins, aucun téléchargement ;
- aucun upload, aucun bucket, aucune clé ;
- aucune écriture MongoDB ;
- aucune modification du code applicatif ou de la collection Pinterest.

---

## 7. Conclusion

**0 média Pinterest n'est autorisé.** Les 279 candidats vidéo sont `permission_required` et les 127 cartes non confirmées sont `pending_verification` ; les 406 restent en conservation `metadata_only`. Aucun téléchargement, upload ou stockage cloud ne doit être lancé avant obtention de preuves de droits et approbation explicite de l'utilisateur.
