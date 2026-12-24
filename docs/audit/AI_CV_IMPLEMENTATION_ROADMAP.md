# AI / CV IMPLEMENTATION ROADMAP — Sport Energy

**Date d'audit :** 2025-07-14  
**Commit de référence :** `6405c5c32bdf64fdaeff864e8c182928f6cc9806`  
**SDK Flutter actuel :** 3.50.1 — Dart 3.14.0  
**Contrainte pubspec.yaml :** `sdk: ^3.9.2`  
**Mode :** Lecture seule — aucun fichier modifié

---

## 1. Dépendances manquantes par phase

### Phase IA de base (Edge Functions + Proxy) — partiellement en place

| Package | Statut actuel | Raison de l'absence | Action |
|---|---|---|---|
| `permission_handler` | ❌ Absent | Non ajouté lors de l'intégration caméra | Ajouter dans `pubspec.yaml` ; déclarer `CAMERA` dans `AndroidManifest.xml` et `NSCameraUsageDescription` dans `ios/Runner/Info.plist` |
| `image_picker` | ❌ Absent | Non ajouté malgré `meal_photo_analysis_page.dart` présent | Ajouter dans `pubspec.yaml` ; requis pour analyse photo repas et photos progression |
| `mobile_scanner` | ❌ Absent | Non ajouté malgré `barcode_scan_page.dart` présent | Ajouter dans `pubspec.yaml` ; requis pour scan code-barres réel |

### Phase CV — Pose Detection

| Package | Statut actuel | Version recommandée | Compatibilité Dart 3.14 / Flutter 3.50 | Risque |
|---|---|---|---|---|
| `google_mlkit_pose_detection` | ❌ Absent | ^0.14.0+ recommandé | ✅ ML Kit 0.14+ supporte Dart 3.x | Taille APK +20–30 MB |
| `tflite_flutter` (alternative) | ❌ Absent | ^0.10.0 | ⚠️ Compatibilité Flutter 3.50 non confirmée — prototype obligatoire | Taille APK +15–25 MB |
| `camera` | ✅ Présent | ^0.12.2 | ✅ OK | — |
| `permission_handler` | ❌ Absent | ^11.0.0+ | ✅ | Crash potentiel sans déclaration permissions |

### Phase CV — Analyse Photo Repas

| Package | Statut actuel | Version recommandée | Compatibilité | Risque |
|---|---|---|---|---|
| `image_picker` | ❌ Absent | ^1.0.0+ | ✅ | Bloque `meal_photo_analysis_page.dart` et photos progression |

### Phase CV — Scan Code-barres

| Package | Statut actuel | Version recommandée | Compatibilité | Risque |
|---|---|---|---|---|
| `mobile_scanner` | ❌ Absent | ^5.0.0+ | ✅ Flutter 3.x | Bloque `barcode_scan_page.dart` |

### Phase 3D Anatomique Interactive

| Package | Statut actuel | Évaluation nécessaire | Risque |
|---|---|---|---|
| `flutter_3d_controller` | ❌ Absent | Prototype sur appareil réel obligatoire | Compatibilité Flutter 3.50 non confirmée |
| `flutter_scene` | ❌ Absent | Prototype sur appareil réel obligatoire | Compatibilité Flutter 3.50 non confirmée — package expérimental |
| `model_viewer_plus` | ✅ Présent v1.9.0 | Limitations : WebView, pas de sélection mesh | Pas de raycasting ; injection JavaScript requise pour hot-spots |

### Phase Paiements Réels

| Package | Statut actuel | Version recommandée | Risque |
|---|---|---|---|
| `in_app_purchase` | ❌ Absent | ^3.0.0+ (officiel Google/Apple) | Rejet stores si abonnements numériques sans ce package |
| `purchases_flutter` (RevenueCat) | ❌ Absent | ^6.0.0+ (alternative gérée) | Alternative à `in_app_purchase` |

### Phase Sécurité / Chiffrement

| Package | Statut actuel | Version recommandée | Risque |
|---|---|---|---|
| `flutter_secure_storage` | ❌ Absent | ^9.0.0+ | Bloque stockage tokens sécurisé et clé de chiffrement DB |
| `sqlcipher_flutter_libs` | ❌ Absent | ^0.3.0+ | Bloque SQLite chiffré (P0-1) |

### Phase Score Récupération / Santé

| Package | Statut actuel | Risque |
|---|---|---|
| `health` / Health Connect | ❌ Absent | Bloque `recovery_score_page.dart` données réelles ; nécessite Android Health Connect API (SDK 34+) et Apple HealthKit + scopes de consentement |

---

## 2. Compatibilité SDK ^3.9.2

Le constraint `sdk: ^3.9.2` dans `pubspec.yaml` est compatible avec la version actuelle (Dart 3.14.0).

| Package envisagé | Compatibilité Dart 3.9+ | Note |
|---|---|---|
| `google_mlkit_pose_detection ^0.14.0+` | ✅ | ML Kit 0.14 testé avec Dart 3.x |
| `tflite_flutter ^0.10.0` | ⚠️ | Vérifier les issues connues avec Flutter 3.50 — prototype obligatoire |
| `flutter_scene` | ⚠️ | Package expérimental — API peut changer |
| `flutter_3d_controller` | ⚠️ | Vérifier maintien actif du package |
| `permission_handler ^11.0.0+` | ✅ | Compatible Dart 3.x |
| `image_picker ^1.0.0+` | ✅ | Compatible |
| `mobile_scanner ^5.0.0+` | ✅ | Compatible Flutter 3.x |
| `in_app_purchase ^3.0.0+` | ✅ | Package officiel Flutter |
| `flutter_secure_storage ^9.0.0+` | ✅ | Compatible |
| `sqlcipher_flutter_libs ^0.3.0+` | ⚠️ | Vérifier support Windows (non prioritaire) |
| `health` package | ⚠️ | Dépend des SDKs natifs (Android 34+, iOS HealthKit) |

**Contrainte de mise à jour des dépendances existantes :**  
31 packages ont des versions plus récentes incompatibles avec les contraintes actuelles. Avant d'ajouter de nouveaux packages, évaluer si une mise à jour des contraintes existantes est nécessaire (risque de conflits de versions).

---

## 3. Ordre d'implémentation recommandé

### Étape 1 — Pré-requis obligatoires (toutes phases)
Priorité maximale — débloque toutes les phases suivantes.

1. **P0-5 traité pour les nouvelles bases** : le seed admin `admin@admin.com`/`123456` est retiré ; les comptes existants sont préservés. Définir un approvisionnement administrateur côté backend avant le déploiement.
2. **Corriger P0-7** : aligner la version déclarée de `WorkoutDatabaseHelper` avec la version réelle de la DB (v11) pour éviter le downgrade SQLite.
3. **Corriger P0-8** : implémenter le reset mot de passe réel via `SupabaseService` (1 jour de travail).
4. **Corriger P1-13** : déclarer `assets/data/exercise_catalog.json` et `assets/data/nutrition_catalog.json` dans `pubspec.yaml`.
5. **Déclarer permissions Android/iOS** : `CAMERA` dans `AndroidManifest.xml`, `NSCameraUsageDescription` dans `Info.plist`.

### Étape 2 — Avant Computer Vision (caméra, pose)

1. Ajouter `permission_handler` dans `pubspec.yaml`.
2. Ajouter `google_mlkit_pose_detection` (ou évaluer `tflite_flutter` sur appareil réel).
3. Supprimer ou implémenter `CameraPoseValidationService` (MethodChannel sans handler natif = crash immédiat si appelé — P1-7).
4. Télécharger le fichier modèle MediaPipe Pose Landmarker Lite (~5 MB) dans `assets/models/`.
5. Déclarer le modèle dans `pubspec.yaml` assets.
6. Enregistrer la version du modèle dans `pose_sessions.modelVersion`.

### Étape 3 — Avant analyse photo repas et photos progression

1. Ajouter `image_picker` dans `pubspec.yaml`.
2. Ajouter une route pour `meal_photo_analysis_page.dart` dans `AppRoutes` et `main.dart`.
3. Vérifier que la limite de taille photo (max 4 MB déjà dans `meal_analysis_service.dart`) est respectée.

### Étape 4 — Avant scan code-barres

1. Ajouter `mobile_scanner` dans `pubspec.yaml`.
2. Intégrer l'API Open Food Facts (par code-barres, pas dump complet).
3. Remplacer le produit Nutella hardcodé dans `barcode_scan_page.dart` par des données réelles.
4. Ajouter une bannière DÉMO sur `barcode_scan_page` en attendant l'intégration complète.

### Étape 5 — Avant analytics historiques

1. Créer la table `water_tracking` (absente — P1-5) : schéma `userId, date, glasses, recordedAt`.
2. Créer la table `calorie_logs` (absente) : schéma `userId, date, totalKcal, recordedAt`.
3. Persister les données `water_tracker_page.dart` et `calories_page.dart` en SQLite.
4. Brancher `rpe_feedback_page.dart` sur la persistance SQLite (actuellement non persisté).
5. Brancher `workout_summary_page.dart` sur les données réelles de `active_session_page.dart`.

### Étape 6 — Avant paiements réels

1. Ajouter `in_app_purchase` ou `purchases_flutter` (RevenueCat).
2. Implémenter un webhook de vérification côté Supabase Edge Function.
3. Corriger `userId: 'demo-user'` dans `subscription_page.dart` (lignes 27, 38, 71).
4. Résoudre le choix de la passerelle de paiement légale selon le pays d'immatriculation (Konnect pour TND, Stripe pour EUR — les deux nécessitent une vérification backend).

### Étape 7 — Avant chiffrement DB

1. Évaluer les plateformes cibles prioritaires (Android/iOS requis ; Windows secondaire).
2. Ajouter `flutter_secure_storage` pour stocker la clé de chiffrement.
3. Ajouter `sqlcipher_flutter_libs`.
4. Migrer la DB existante vers le format chiffré (migration critique — backup obligatoire).

### Étape 8 — Avant 3D anatomique réelle

1. Sourcer un modèle GLB anatomique humain libre (Sketchfab CC0, OpenHuman ou production propre) — aucun GLB anatomique présent dans le projet.
2. Évaluer `flutter_scene` vs `model_viewer_plus` + injection JavaScript pour hot-spots musculaires (prototype sur appareil physique obligatoire).
3. Vérifier la compatibilité `flutter_scene` avec Flutter 3.50 / Dart 3.14.
4. Budget GLB : < 3 MB, textures ≤ 1024 px.

---

## 4. Risques techniques par phase

### Phase IA de base (en place mais risques résiduels)

| Risque | Niveau | Détail | Mitigation |
|---|---|---|---|
| `GroqService` clé API client en prod | 🔴 Critique | `lib/services/groq_service.dart` lignes 15-16 : clé via `--dart-define` = visible dans le JS compilé sur le web | Désactiver `GroqService` pour les builds de production ; router 100 % via `AiProxyService` |
| Edge Functions sans rate limiting | 🔴 Critique | CORS `*` + `--no-verify-jwt` = quota IA consommable par quiconque | Implémenter Supabase RLS + rate limiting sur les fonctions |
| Données tunisiennes kcal non sourcées | 🟠 Haute | Écart potentiel > 15 % sur les kcal (seuil CDC §6.4) | Remplacer par lookup `nutrition_catalog.json` (CIQUAL) |

### Phase Computer Vision (caméra + pose ML)

| Risque | Niveau | Détail | Mitigation |
|---|---|---|---|
| `CameraPoseValidationService` = MethodChannel sans handler natif | 🔴 Critique | Crash immédiat si appelé sur Android/iOS (P1-7) | Supprimer ce service ou implémenter le handler natif avant tout test sur appareil |
| Permissions `CAMERA` non déclarées | 🔴 Critique | `AndroidManifest.xml` : `CAMERA` absente ; iOS : `NSCameraUsageDescription` absente — crash garanti | Déclarer avant tout test sur appareil physique |
| `google_mlkit_pose_detection` taille APK | 🟠 Haute | +20–40 MB sur l'APK ; APK debug actuel ~232 MB (peut dépasser 100 MB en release sans obfuscation) | Évaluer modèle Lite (5 MB) ; activer `--obfuscate --split-debug-info` pour le build release |
| Compatibilité `tflite_flutter` / Flutter 3.50 | 🟠 Haute | Non confirmée — des problèmes de compilation ont été signalés avec les versions récentes de Flutter | Prototype sur appareil réel avant intégration |
| Obfuscation build release absente | 🟡 Moyenne | Aucun rapport ne mentionne `--obfuscate --split-debug-info` | Ajouter dans le workflow CI |

### Phase 3D Anatomique Interactive

| Risque | Niveau | Détail | Mitigation |
|---|---|---|---|
| Aucun GLB anatomique humain libre | 🔴 Critique | `model_3d_viewer.dart` utilise `Astronaut.glb` démo — aucun asset anatomique présent | Sourcer Sketchfab CC0 ou OpenHuman avant d'implémenter |
| `model_viewer_plus` pas de sélection mesh | 🟠 Haute | WebView ne supporte pas le raycasting — sélection musculaire par grille de cartes seulement | Évaluer `flutter_scene` ou injection JavaScript + hot-spots définis dans le GLTF |
| `flutter_scene` compatibilité Flutter 3.50 | 🟠 Haute | Package expérimental — API peut changer entre versions Flutter | Prototype obligatoire sur appareil physique |

### Phase Paiements Réels

| Risque | Niveau | Détail | Mitigation |
|---|---|---|---|
| Rejet stores Apple/Google | 🔴 Critique | Abonnements numériques in-app doivent utiliser `in_app_purchase` ou RevenueCat — Konnect/Stripe seul = rejet | Ajouter `in_app_purchase` avant toute soumission |
| Vérification webhook absente | 🔴 Critique | `verifyPayment()` retourne toujours `success: true` — tout paiement simulé est validé | Implémenter webhook signé côté Supabase Edge Function |
| `userId: 'demo-user'` hardcodé | 🔴 Critique | Tout utilisateur peut déclencher un paiement simulé avec un ID bidon (P0-2) | Remplacer par l'ID utilisateur authentifié depuis `AuthProvider` |
| Pays d'immatriculation non tranché | 🟠 Haute | Bloque le choix de la passerelle légale (Konnect TND vs Stripe EUR) | Décision produit requise avant implémentation |

### Phase Score Récupération / Santé

| Risque | Niveau | Détail | Mitigation |
|---|---|---|---|
| Android Health Connect API SDK 34+ requis | 🟠 Haute | Exclut les appareils Android < 14 | Définir le minSdkVersion cible avant intégration |
| Apple HealthKit scopes et consentements | 🟠 Haute | Revue App Store obligatoire pour chaque scope de santé demandé | Lister uniquement les scopes strictement nécessaires |
| Tests sur appareils réels obligatoires | 🟡 Moyenne | Health Connect ne fonctionne pas sur émulateur | Prévoir accès à des appareils physiques Android 14+ et iPhone |
