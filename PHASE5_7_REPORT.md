# Phase 5 (Mode hors ligne) & Phase 7 (Prototype 3D) — Rapport

## Fichiers créés
- `lib/services/connectivity_service.dart` — Détection connectivité réseau (ChangeNotifier)
- `lib/services/offline_queue_service.dart` — File d'attente SQLite pour requêtes IA hors ligne
- `lib/services/sync_service.dart` — Synchronisation au retour en ligne
- `lib/widgets/common/connectivity_banner.dart` — Bannière UI mode hors ligne
- `lib/widgets/common/model_3d_viewer.dart` — Widget GLB réutilisable avec fallback
- `lib/pages/athlete/muscle_map_page.dart` — Prototype carte musculaire 3D
- `test/services/connectivity_test.dart`
- `test/services/offline_queue_test.dart`
- `test/widgets/model_3d_viewer_test.dart`

## Fichiers modifiés
- `pubspec.yaml` — Ajout connectivity_plus, model_viewer_plus, webview_flutter_platform_interface (dev)
- `lib/main.dart` — Ajout ConnectivityService provider, SyncService init, MuscleMapPage route
- `lib/services/groq_service.dart` — Détection offline + enqueue avant appels IA
- `lib/pages/athlete/athlete_home_dashboard_view.dart` — Bannière + card Carte musculaire
- `lib/pages/ai/calories_calculator_page.dart` — Bannière offline
- `lib/pages/ai/ask_me_gym_page.dart` — Bannière offline
- `lib/widgets/common/model_3d_viewer.dart` — Import corrigé (material_ui au lieu de flutter/material)
- `test/services/connectivity_test.dart` — Variable locale renommée (suppression underscore)
- `test/widgets/model_3d_viewer_test.dart` — Import material_ui, ajout dépendance explicite webview_flutter_platform_interface

## flutter analyze
```
Analyzing mobile_application...
No issues found! (ran in 4.8s)
```

## flutter test
```
00:00 +0: loading test/data/tunisian_dishes_test.dart
00:00 +1: TunisianDishesData contient au moins 20 plats
00:00 +2: TunisianDishesData contient du couscous
00:00 +3: TunisianDishesData tous les plats ont une portion > 0
00:00 +4: TunisianDishesData tous les plats ont une catégorie non vide
00:00 +5: TunisianDishesData contient des plats de catégorie Plat principal
00:00 +6: allDishes list is not empty
00:00 +7: allDishes contains items in Plat principal or Entree category
00:00 +8: allDishes all dishes have defaultPortionG greater than 0
00:00 +9: allDishes all dishes have a non-empty name
00:00 +10: allDishes all dishes have a non-empty category
00:00 +11: IMCData — validation des bornes taille 50 cm est valide (borne basse)
00:00 +12: IMCData — validation des bornes taille 280 cm est valide (borne haute)
00:00 +13: IMCData — validation des bornes poids 2 kg est valide (borne basse)
00:00 +14: IMCData — validation des bornes calcul précis : 70kg / (1.75m)² = 22.86
00:00 +15: IMCData — validation des bornes calcul précis : 90kg / (1.65m)² = 33.06 → Obésité
00:00 +16: IMCData — validation des bornes calcul précis : 55kg / (1.80m)² = 16.97 → Sous-poids
00:00 +17: IMCData calcule IMC correctement
00:00 +18: IMCData retourne null si taille nulle
00:00 +19: IMCData retourne null si poids nul
00:00 +20: IMCData statut Sous-poids pour IMC < 18.5
00:00 +21: IMCData statut Normal pour IMC entre 18.5 et 25
00:00 +22: IMCData statut Surpoids pour IMC entre 25 et 30
00:00 +23: IMCData statut Obésité pour IMC >= 30
00:00 +24: Utilisateur fromJson creates a valid Utilisateur from a JSON map
00:01 +25: Utilisateur fromJson treats isActive == 0 as false
00:01 +26: Utilisateur toJson includes height and weight fields
00:01 +27: Utilisateur toJson round-trips core fields correctly
00:01 +28: Utilisateur copyWith updates only the specified fields
00:01 +29: Utilisateur copyWith with no arguments returns equivalent object
00:01 +30: AuthProvider état initial : non authentifié
00:01 +31: AuthProvider logout remet l'état à zéro
00:01 +32: AuthProvider canManageWorkouts est false sans utilisateur
00:01 +33: CoachProgramProvider instantiation sans crash
00:01 +34: ConnectivityService instantiation sans crash
00:01 +35: ConnectivityService isOnline est un bool
00:02 +36: GroqService - configuration instanciation sans crash
00:02 +37: OfflineQueueEntry toMap et fromMap round-trip
00:02 +38: WorkoutService getProgramsForAthlete avec liste vide retourne liste vide
00:02 +39: Validation IMC bornes taille null et poids null → IMC null
00:02 +40: Validation IMC bornes poids null → IMC null
00:02 +41: Validation IMC bornes taille null → IMC null
00:02 +42: Validation IMC bornes valeurs valides → IMC non null
00:02 +43: Validation IMC bornes getIMCStatus retourne Non calculé si taille null
00:02 +44: Model3DViewer affiche le widget sans crash
00:03 +45: Model3DViewer affiche l'indicateur de chargement initialement
00:03 +46: Model3DViewer respecte la hauteur passée en paramètre
00:03 +46: All tests passed!
```

## Évaluation model_viewer_plus

### Avantages
- Rendu GLB natif via WebView + model-viewer web component
- Rotation, zoom, éclairage automatique
- Intégration Flutter simple (un seul widget)
- Support des animations GLB (autoplay)

### Limites
- Rendu via WebView, pas natif Flutter — performances inférieures aux solutions 3D natives
- Sélection de zones anatomiques 3D non triviale : nécessite hot-spots ou raycasting côté JS
- Modèle anatomique GLB sous licence libre à identifier (source vérifiée requise)
- API onWebViewCreated peut varier selon les versions

### Verdict CDC §9
model_viewer_plus est adapté pour un prototype et une prévisualisation de modèles 3D.
Pour la production, il faut : (1) un modèle GLB anatomique sous licence libre vérifiée,
(2) une couche de hot-spots JavaScript pour mapper les zones musculaires,
(3) un canal platform channel ou JS injection pour la communication Flutter ↔ WebView.

## Ce qui reste

### Phase 4 (Backend + Proxy IA)
- Proxy backend Groq (Node.js/FastAPI) pour sécuriser la clé API
- Authentification JWT serveur
- API REST pour séances (sync bidirectionnelle)
- Rate limiting, circuit breaker, retry avec exponential backoff

### Phase 6 (Paiements)
- Intégration passerelle paiement (Stripe/PayPal)
- Idempotency des transactions
- Webhook de confirmation
- Sécurité PCI-DSS : tokenisation, TLS, audit log
