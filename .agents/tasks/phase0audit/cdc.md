# Audit Phase 0 — Branche 4 : Gaps par rapport au CDC v2 (SPORT_ENERGY_VISUAL_TRANSFORMATION.md)

**Date :** 2 décembre 2026 · **Aucune modification de code.**
**Base analysée :** `lib/` (theme, pages, services, data, models, routes), `pubspec.yaml` (SDK `^3.9.2`, Flutter 3.50.1 / Dart 3.14.0 installé), `supabase/functions/`, rapports PHASE1→PHASE5_7, AUDIT.md.

> Contexte SDK : `flutter --version` → Flutter 3.50.1 stable, Dart 3.14.0. La contrainte `sdk: ^3.9.2` du pubspec est satisfaite.

---

## 1. Tableau des gaps par fonctionnalité CDC v2

| Fonctionnalité CDC v2 | État actuel | Gap à combler |
|---|---|---|
| **Thème Athletic Dark** (noir/anthracite/vert lime) | **Partiel** | `lib/theme/sport_energy_colors.dart` + `sport_energy_theme.dart` existent (tokens lime `0xFFB7FF35`, fonds `0xFF090B0A`/`0xFF101411`), `main.dart` applique `SportEnergyTheme.darkTheme()`. Mais ~15+ écrans (admin/*, body_metrics, rpe_feedback, workout_summary, forgot_password, add_edit_workout_dialog, premium_guard, etc.) utilisent encore l'ancien vert Material `0xFF2E7D32`/`0xFF4CAF50` et des couleurs Google (`0xFF4285F4`, `0xFFEA4335`). Migration complète des écrans restants vers les tokens ; extraire les couleurs inline dans les tokens. |
| **Catalogue vidéos d'exercices** | **Partiel (structure sans média)** | `Exercise.videoUrl` existe mais peuplé d'URLs factices `https://example.com/*.mp4` (`lib/services/exercise_data.dart`). Aucun lecteur : `video_player` absent du pubspec, aucun widget de lecture. Pas de modèle `ExerciseMedia` (license, attribution, thumbnail, duration). Pas de repository/cache. Vidéos réelles sous licence à sourcer ; lecteur (play/pause/plein écran/vitesse/états d'erreur) à construire ; champs CDC (muscles, respiration, erreurs fréquentes, matériel) manquent au modèle `Exercise`. |
| **Modèles 3D interactifs** (anatomie, équipements) | **Partiel (prototype démo)** | `lib/widgets/common/model_3d_viewer.dart` (model_viewer_plus, rotation/zoom/fallback 2D) et `lib/pages/athlete/muscle_map_page.dart` existent, mais le modèle chargé est `Astronaut.glb` de modelviewer.dev (démo, pas anatomie). Pas de meshes musculaires séparés/sélectionnables, pas d'équipements 3D, pas d'animations. Sourcing de modèles GLB d'anatomie (licence vérifiée), intégration sélection de muscle → fiche, optimisation mobile, fallback 2D systématique. |
| **Affiches de campagne 3D** | **Absent** | Aucun asset de campagne, pas de modèle `CampaignPoster`, pas de route/écran d'affichage, pas de CTA. Créer la bibliothèque d'affiches (assets originaux), le modèle, l'écran d'intégration home/défis avec `ctaRoute` validé et expiration. |
| **Profil intelligent + historique mesures + IMC** | **Partiel** | `IMCCard` (lib/widgets/imc_card.dart) calcule l'IMC de façon déterministe avec validation de bornes (50–280 cm / 2–650 kg) + tests (`test/models/imc_bounds_test.dart`). Table `users` SQLite stocke height/weight/age/gender. Mais : aucun historique des mesures (pas de table `body_measurements`, pas de modèle `BodyMeasurement`), `body_metrics_page.dart` et `progress_charts_page.dart` affichent des données statiques "Données d'exemple", pas de graphiques réels, pas d'objectifs, pas de détection d'outliers, pas d'intégration balances/Health Connect. |
| **Computer Vision (pose + répétitions squat/curl)** | **Absent** | Aucune dépendance caméra, TFLite, MediaPipe ou ML Kit. Aucun code pose/compteur. `barcode_scan_page.dart` est un placeholder. Ajouter caméra + pose detection (ML Kit / MediaPipe / MoveNet à benchmarker), squelette overlay, machine à états angles, comptage répétitions, feedback, calibration, isolation thread UI. |
| **AI Adaptive Coach** (programmes personnalisés, explicables) | **Absent (préalables partiels)** | Le coaching est du CRUD manuel (`coach_service.dart` : create/update/duplicate program). `rpe_feedback_page.dart` collecte la fatigue perçue mais n'est pas branchée sur une génération de programme. `ask_me_gym_page.dart` = Q&A LLM générique, pas un générateur de programme. Construire le service de recommandation (règles déterministes + LLM pour l'explication), adapter selon objectifs/RPE/historique, faire confirmer l'utilisateur. |
| **Nutrition Vision (photo → aliments → portions)** | **Absent** | Aucun `image_picker`, aucun service d'analyse d'image de repas. Le calcul calories actuel part d'une sélection manuelle de plats. Ajouter image_picker, consentement, analyse (Edge Function vision ou LLM multimodal), suggestions avec fourchettes/incertitude, confirmation utilisateur, calcul depuis la base nutritionnelle. |
| **AI Nutrition Coach tunisien** | **Partiel** | `lib/data/tunisian_dishes_data.dart` (30+ plats, portions, catégories) + `calories_calculator_page.dart` (sélection + portions via `AiProxyService`/Edge Function). Mais : valeurs nutritionnelles "estimations standard — à valider avec CIQUAL/USDA" (mention explicite dans le fichier), le LLM calcule les calories (contraire au contrat IA : les valeurs doivent venir d'une base sourcée), `meal_journal_page.dart` est statique DEMO. Sourcing CIQUAL/USDA, calcul déterministe depuis la base, suivi macros réel, journal connecté aux données. |
| **Recovery / Readiness score** | **Partiel (mock)** | `recovery_score_page.dart` affiche un score codé en dur (72, bannière "données de démonstration"). Pas de données sommeil/HRV, pas de calcul réel. Récupérer charge d'entraînement réelle + RPE enregistré + sommeil (si consentement Health Connect) et calculer un score explicable. |
| **Smart Progress (rapports hebdo, tendances)** | **Absent** | `progress_page.dart` a un bouton "Photos" `onPressed: () {}` (bouton inactif), `progress_charts_page.dart` affiche des séries statiques. Pas de package de graphiques, pas de rapport hebdo. Intégrer fl_chart + rapports basés sur les vraies séances (SQLite workouts / Supabase). |
| **Backend / données réelles (Supabase)** | **Partiel** | `supabase_service.dart` + `session_sync_repository.dart` (sync séances) + 2 Edge Functions (`ai-ask`, `ai-calories`) + `admin_backend_status_page.dart` existent. Mais : SQLite local reste la source de vérité (auth 100 % locale, JWT signé client, bcrypt client — noté P0-04 non résolu), pas de migrations SQL Supabase publiées, pas de RLS, le fallback `GroqService` garde une clé côté client, `payment_service.dart` est DEMO. Auth Supabase à migrer, schéma + RLS + quotas IA, suppression du fallback clé client. |

### Résumé chiffré
- **Existant (conforme) : 0** (aucune feature CDC v2 n'est complète ; le calcul IMC dans IMCCard est le composant le plus abouti mais isolé)
- **Partiel : 8** (Thème, Catalogue vidéos [structure], 3D [prototype démo], Profil/IMC, AI Nutrition tunisien, Recovery [mock], Backend Supabase, et la base RPE qui préexiste à l'Adaptive Coach)
- **Absent : 4** (Affiches campagne 3D, Computer Vision, Nutrition Vision, Smart Progress) — l'AI Adaptive Coach est absent en tant que tel mais compte parmi les partiels via ses prérequis (RPE, programmes, LLM proxy).

---

## 2. Dépendances manquantes pour les phases 1–7 du CDC

Environment : Dart `^3.9.2` (Dart 3.14.0 effectif), Flutter 3.50.1 stable. Compatibilité jugée sur ce couple.

| Package | Usage (phase CDC) | Compatibilité / remarques |
|---|---|---|
| `video_player` (~2.14.x, oct. 2026) | Lecteur vidéo (Phase 2 vidéos) | ✅ Compatible Flutter 3.50 / Dart 3.14 (plugin officiel flutter.dev, Android/iOS/macOS/web). À fixer via `flutter pub add video_player` et vérifier au `pub outdated`. |
| `chewie` (optionnel) | Contrôles UI du lecteur (vitesse, plein écran) | ✅ Compatible ; à n'ajouter que si l'UI custom n'absorbe pas le besoin (la vitesse 0.5x–2x exigée par le CDC est gérable en custom). |
| `camera` / `camera_android` / `camera_avfoundation` | Flux caméra (Phase CV) | ✅ Maintenu par flutter.dev, compatible. Alternative : `camera` n'est pas indispensable si ML Kit fournit `InputImage` depuis `Image` — mais pour du live il faudra `camera` ou `camera_android_camerax`. |
| `google_mlkit_pose_detection` (~0.14+ ; famille google_mlkit mise à jour 2026) | Landmarks pose 33 points (Phase CV) | ✅ Le plus direct pour Flutter (on-device, aucune clé). Contrainte : Android minSdk 21+, iOS 15+, poids modèle ~. Préférer MediaPipe Tasks uniquement si besoin de modèle custom ; ML Kit suffit pour squat/curl. |
| `tflite_flutter` (MoveNet) | Alternative pose si ML Kit insuffisant | ⚠️ Historiquement inégalement maintenu ; vérifier le dépôt actif sur pub.dev avant adoption. À considérer seulement si benchmark MediaPipe/ML Kit insuffisant (le CDC demande d'ailleurs la comparaison). |
| `fl_chart` | Graphiques historique poids/IMC/progrès (Phases 4, Smart Progress) | ✅ Compatible, standard de facto. Aucun package de chart n'est aujourd'hui dans le pubspec. |
| `image_picker` | Photo de repas (Nutrition Vision) + éventuel avatar | ✅ Compatible, plugin flutter.dev. |
| `image_picker_for_web` | Parité web si ciblé | Optionnel selon cibles. |
| `health` (~v11+) | Health Connect / Apple Health (poids, sommeil — opt-in) | ✅ Compatible ; requiert permissions Android `health` scopes et consentement explicite exigé par le CDC. Vérifier la version exacte à l'ajout (API 3.0 breaking, maintenant stabilisée). |
| `permission_handler` | Permissions caméra/photos (Phases CV, Nutrition Vision) | ✅ Compatible ; nécessaire dès la Phase CV (CDC §8 consentements). |
| `flutter_secure_storage` | Stockage jetons (déjà recommandé AUDIT P0-03) | ✅ Compatible ; requis pour la migration auth Supabase. |
| 3D : `model_viewer_plus` **déjà présent** (^1.9.0) vs `flutter_3d_controller` / `flutter_scene` | Anatomie 3D interactive (Phase 3 CDC) | Le widget existe ; `model_viewer_plus` (WebView) ne supporte pas la sélection de mesh individualisée facilement → évaluer `flutter_3d_controller` (glTF + interactions) ou `flutter_scene` (Impeller, en maturité). Décision à trancher au prototype sur appareil réel (CDC §3). |
| `google_mlkit_image_labeling` (ou Edge Function multimodale) | Détection aliments sur photo (Nutrition Vision) | ✅ ML Kit compatible ; l'analyse fine des plats reste plus fiable via LLM multimodal côté Edge Function (clé jamais dans le client). |
| `drift` ou SQL migrations Supabase (`supabase/db`) | Persistance historique mesures, PoseSession, MealAnalysis | Pas un package Flutter : à faire en migrations SQL Supabase + RLS. `sqflite` existant suffit côté local. |

### Points de vigilance
1. `material_ui: ^1.1.0` (alias de `flutter/material`) est utilisé partout via `import 'package:material_ui/material_ui.dart'` — aucun des packages ci-dessus n'entre en conflit, mais vérifier les imports dans chaque nouveau widget.
2. Le fallback `AiProxyService` → `GroqService` avec clé `--dart-define` côté client reste présent : toute nouvelle feature IA (Nutrition Vision, Adaptive Coach) doit passer exclusivement par les Edge Functions, sinon on perpétue le problème P0.
3. Licences assets : les URLs `example.com` du champ `videoUrl` et le `Astronaut.glb` partagé ne sont pas des sources exploitables commercialement — le sourcing (QEVD, Mendeley, production propre) est un prérequis de la Phase 1 du CDC avant toute intégration.
4. Données tunisiennes : les valeurs nutritionnelles actuelles sont des estimations non sourcées ; le CDC exige CIQUAL 2025 / USDA comme base de calcul déterministe (le LLM ne doit que reformater/expliquer, jamais calculer).

---

## 3. Priorités suggérées (synthèse)

1. **P0 — Sécurité/backend** : migrer l'auth vers Supabase (supprime JWT/bcrypt client, clé IA client), publier le schéma + RLS. Prérequis de toutes les features IA qui doivent stocker des données.
2. **P1 — Catalogue vidéos réel** : dépendance `video_player` + sourcing sous licence + modèle `ExerciseMedia` + lecteur robuste. Impact utilisateur immédiat.
3. **P1 — Profil intelligent** : table `body_measurements` + historique + fl_chart + IMC déjà validé → remplace les écrans statiques body_metrics/progress_charts.
4. **P2 — Computer Vision MVP** (squat/curl) : `camera` + `google_mlkit_pose_detection` + machine à états. Prototype avant extension.
5. **P2 — Nutrition** : base sourcée CIQUAL/USDA + plat tunisiens, calcul déterministe, puis Nutrition Vision (image_picker + Edge Function multimodale).
6. **P3 — 3D anatomie + affiches, Recovery réel, Smart Progress, Adaptive Coach** (dépend des historiques créés en P1/P2 pour avoir de vraies données à analyser).
