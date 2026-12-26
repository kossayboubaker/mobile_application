# SPORT ENERGY — Rapport final d'audit & de finalisation

> Branche de travail : **`version_cloud`** (jamais `main`). Architecture
> conservée : **Flutter + FastAPI + MongoDB** (+ Express `server/` comme API de
> référence / repli). Aucune introduction de Supabase, aucun remplacement
> d'Express.
>
> Ce rapport distingue strictement :
> - ce qui a été **réellement implémenté et vérifié** (tests reproductibles) ;
> - ce qui **n'a pas pu être vérifié dans cet environnement** (absence d'outils).

---

## 1. Environnement de vérification (fait mesuré)

| Outil | Présence | Conséquence |
| --- | --- | --- |
| Python 3.12 (`/workspace/.venv`) | présent | tests backend réels exécutables |
| Node 24 / npm | présent | tests de contrat JS exécutables |
| `ffmpeg` / `ffprobe` | présents | inspection objective des vidéos |
| `pdftoppm` / `gs` | présents | rendu du PDF en images |
| **`flutter` / `dart`** | **ABSENTS** | `flutter pub get/analyze/test` **non exécutables ici** |
| **`adb` / `emulator` / `sdkmanager`** | **ABSENTS** | **aucun test sur émulateur Android réalisé** |

Conclusion honnête : les **tests Flutter et le test sur émulateur Android n'ont
pas pu être exécutés dans cet environnement**. Ils restent à faire sur un poste
disposant du SDK Android (procédure : `docs/ANDROID_DEVICE_TESTING.md`). Aucun
résultat de test Flutter/émulateur n'est revendiqué ci-dessous.

---

## 2. Priorité 1 — Bibliothèque d'exercices & médias (terminée, vérifiée)

### 2.1 Diagnostic du bug média

Historiquement, le catalogue vidéo (`video_catalog.json`) référençait **120
fichiers inexistants** (`data/raw/videos` vide **et gitignoré**). Les médias
réellement présents et **commités** sont dans **`fitness_gym_works/`**.

### 2.2 Inventaire des médias (`fitness_gym_works/`)

Source : `docs/media/fitness_gym_works_inventory.md` (généré par
`scripts/media_inventory.py`).

| Indicateur | Valeur |
| --- | --- |
| Fichiers médias | 131 |
| Vidéos (MP4) | 112 |
| Images (JPG/PNG) | 17 |
| GIF | 2 |
| Illisibles / corrompus | 0 |
| Doublons exacts (SHA-256) | 29 fichiers en trop |
| Poids total | 243,6 Mo |

### 2.3 Intégration réelle dans les fiches d'exercices

Chaîne vérifiée de bout en bout (lecture de code) :

1. `data/processed/local_video_mapping.json` — **30 exercices** câblés à un
   fichier réel, avec `file`, `url` normalisée, `sha256`, dimensions, durée.
2. `server/src/seed.js` — importe `catalog_payload` et pose le champ
   `localVideo` = URL locale normalisée (`/media/videos/<nom encodé RFC 3986>`).
3. `server/src/server.js` — sert `/media/videos` depuis `fitness_gym_works/`
   (avec repli), `config.fitnessMediaDir`.
4. `lib/services/exercise_catalog_repository.dart` — résout
   `payload.localVideo` → `MongoApiService.baseUrl + '/media/videos/…'` →
   `Exercise.videoUrl`.
5. `lib/pages/workout/exercice_library_page.dart` → ouvre
   `ExerciceDetailPage` (`lib/pages/workout/exercice_detail_page.dart`) qui
   affiche `VideoPlayerWidget` (`lib/widgets/common/video_player_widget.dart` :
   lecture/pause, scrub, mute, plein écran, reprise, états chargement/erreur +
   « Réessayer »).

**Preuves de vérification réelles :**

- `node server/src/catalog_payload_test.js` → **6/6** : chaque URL locale se
  décode vers un **fichier existant** ; les payloads câblés contiennent bien
  `localVideo` démarrant par `/media/` ; un exercice non câblé **ne fabrique
  pas** de vidéo ; repli distant conservé.
- Serveur média HTTP réel : `GET /media/videos/<nom encodé>` →
  **200 `video/mp4`, 1 377 195 octets** (taille égale au mapping) ; fichier
  absent → **404 JSON**.

### 2.4 Stratégie de packaging (documentée)

Les vidéos sont **servies par l'API** (`fitness_gym_works/` committé), **non
embarquées** dans les assets Flutter (112 MP4 ≈ 244 Mo : trop lourd pour le
bundle). Aucune URL distante inventée : uniquement l'URL locale de l'API.

---

## 3. Priorité 2 — Catalogue SPORT ENERGY (terminée, vérifiée)

- **PDF officiel** : `book_catalogue/SPORT_ENERGY_Catalogue_2026.pdf`
  (A4, 8 pages), généré par `scripts/build_catalogue_pdf.py` (ReportLab) avec la
  palette et les polices du projet. **Aucune mention technique de développement**
  (vérifié par extraction de texte).
- **PDF historique** préservé tel quel :
  `book_catalogue/SPORT_ENERGY_Catalogue_Concept.pdf`.
- **Livraison in-app** : `lib/pages/catalogue/catalogue_page.dart`,
  route `AppRoutes.catalogue` (`/catalogue`), accès depuis les « Actions
  rapides » de l'accueil.
  - présentation native des sections (couverture, sommaire 01→06, aperçu) avec
    les composants de design existants ;
  - **lecture intégrée du PDF réel** : les 8 pages sont rendues en images
    (`assets/catalogue/pages/page-1.png` … `page-8.png`, `pdftoppm -r 150`) et
    affichées dans un lecteur `PageView` + `InteractiveViewer` (défilement, zoom,
    compteur) ;
  - **partage du PDF original** (`SharePlus`), fichier déclaré dans les assets.
- **Aucune nouvelle dépendance** : le lecteur s'appuie sur les pages rendues du
  PDF, ce qui garantit que le document consulté est bien le PDF officiel.

Détails : `docs/catalog/SPORT_ENERGY_CATALOGUE_CONTENT.md`.

---

## 4. Priorité 3 — Autres fonctionnalités

- **IA / ML / Vision** : état détaillé et honnête dans
  `docs/AI_ML_CV_STATUS.md` (aucune fonction fictive présentée comme réelle ;
  dégradations explicites `503` / réponses déterministes locales).
- **Médias (base bibliothèque)** : voir §2.
- Le reste (auth, dashboard, programmes, nutrition, social, notifications,
  stats, abonnements) est **préservé sans réécriture** ; aucune fonctionnalité
  existante n'a été supprimée. Aucune modification de contrat API.

> Rappel méthodologique : une fonctionnalité n'est **pas** déclarée « terminée »
> ici si son exécution dépend d'un test Flutter/émulateur non réalisable dans cet
> environnement. Voir §6.

---

## 5. Priorité 4 — Design & UX

- Écran catalogue construit avec les **tokens d'identité** existants
  (`SportEnergyCard`, `SectionHeader`, `StatusBadge`, `GradientActionButton`,
  `SecondaryActionButton`) et la palette officielle
  `#111820 / #26323B / #F3F5F6 / #D9FF3F`.
- Aucune refonte inutile d'écrans existants (les écrans jugés réussis n'ont pas
  été retouchés).

---

## 6. Priorité 5 — Tests

### 6.1 Tests exécutés réellement (résultats bruts)

| Suite | Commande | Résultat |
| --- | --- | --- |
| Backend FastAPI (mock MongoDB) | `SPORT_ENERGY_TEST_MODE=mock python -m pytest -q` (dans `backend/`) | **127 passed, 22 skipped** |
| Médias locaux | `pytest tests/test_local_media.py` | **7 passed** |
| Contrat payload Node | `node server/src/catalog_payload_test.js` | **6/6** |

### 6.2 Tests **non** exécutés (outils absents)

| Suite | Raison | À faire sur |
| --- | --- | --- |
| `flutter pub get` / `flutter analyze` / `flutter test` | `flutter`/`dart` absents | poste avec Flutter SDK |
| Test fonctionnel sur **émulateur Android** | `adb`/`emulator`/`sdkmanager` absents | poste avec SDK Android |

Aucun test Flutter/émulateur n'est revendiqué comme passé.

---

## 7. API FastAPI / Express modifiées

| Fichier | Nature du changement |
| --- | --- |
| `server/src/config.js` | + `fitnessMediaDir` (dossier médias committé) |
| `server/src/server.js` | service statique `/media/videos` avec repli `fitness_gym_works` |
| `server/src/seed.js` | mapping `local_video_by_exercise` ; n'expose plus de références cassées |
| `server/src/catalog_payload.js` | (nouveau) fonctions pures de construction du payload |
| `backend/tests/conftest.py` | parité `local_video` avec Express pour les tests |

Contrats d'API existants **inchangés** (aucune route supprimée / renommée).

---

## 8. Modèles / collections MongoDB concernés

- `exercises` : champ de payload `localVideo` (URL locale) — alimenté depuis le
  mapping ; aucune référence cassée.
- `videos` : `local_url` / `local_file` exposés **uniquement** si le fichier
  existe (sinon `null`).
- `feature_content` : attributions neutres, basées sur le média local réel.

---

## 9. Écrans Flutter modifiés / ajoutés

| Fichier | Nature |
| --- | --- |
| `lib/pages/catalogue/catalogue_page.dart` | **nouveau** — présentation + lecteur PDF in-app + partage |
| `lib/routes/app_routes.dart` | + route `catalogue` (`/catalogue`) |
| `lib/main.dart` | import + enregistrement de la route |
| `lib/pages/home/home_page.dart` | + action « Catalogue » |
| `pubspec.yaml` | + assets `assets/catalogue/pages/` et le PDF officiel |

---

## 10. Vidéos / GIFs / images intégrés

- **Vidéos** : 30 exercices câblés à un fichier réel de `fitness_gym_works/`
  (lecture via le lecteur vidéo de l'app).
- **Images** : 17 images inventoriées ; utilisées comme supports dans le catalogue
  uniquement lorsqu'elles sont pertinentes (le PDF officiel n'embarque aucune
  photo tierce non licenciée).
- **GIF** : 2 GIF inventoriés ; lisibilité vérifiée.

Licences : statut **« À VÉRIFIER »** documenté sans fausse déclaration →
`docs/media/IMAGE_SOURCES_AND_LICENSES.md`, `docs/media/media_licenses.csv`.

---

## 11. Limites & points ouverts

1. **Tests Flutter/émulateur** non réalisés ici (outils absents) — voir §6.2.
2. **Licences des médias** `fitness_gym_works` non documentées : statut
   honnêtement marqué « À VÉRIFIER » (aucune licence inventée).
3. **Analyse vidéo CV** dépend de la disponibilité serveur (dégradation `503`).
4. **Fonctions à clé** (coach IA qualité LLM, vision repas) : dégradation propre
   documentée dans `docs/AI_ML_CV_STATUS.md`.

---

## 12. Git

- Branche : **`version_cloud`** uniquement.
- Commits descriptifs par phase ; **pas de force push**.
- Les médias committés (`fitness_gym_works/`) sont **préservés**.
- Push vers `origin/version_cloud` (voir l'historique des commits de cette
  session pour les hash).
