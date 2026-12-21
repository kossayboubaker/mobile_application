# Sport Energy — Phase 3 : MVP de vision par ordinateur

## Statut

**Le prototype squat/curl est implémenté et compilé. Les tests logiciels et le démarrage sur émulateur passent. La validation de la précision et de la robustesse sur appareils réels n’est pas terminée : le MVP reste expérimental.**

## Fonctionnalités livrées

- Une action d’analyse apparaît uniquement pour les fiches reconnues comme squat ou curl prises en charge ; les autres exercices ne sont pas présentés comme compatibles.
- Le flux Android demande un accord avant l’ouverture de la caméra. Les images sont traitées localement, sans microphone, fichier photo/vidéo, transfert réseau ou enregistrement automatique.
- Le flux est limité à environ cinq images par seconde et les repères ML Kit sont traités en natif Android. Les angles mesurés sont l’angle genou-hanche-cheville pour le squat et l’angle épaule-coude-poignet pour le curl.
- Une calibration de cadrage exige cinq images consécutives avec les repères articulaires requis suffisamment visibles. Les angles sont lissés sur trois images ; une visibilité insuffisante suspend le comptage et réinitialise le cycle en cours.
- Une machine à états compte les cycles complets, signale une amplitude incomplète et donne des consignes descriptives. Aucun score de qualité, conseil médical ou niveau de précision validé n’est affiché.
- Le comptage manuel reste possible sans caméra et après une erreur caméra.
- À la fin, l’utilisateur choisit séparément de sauvegarder un résumé local. L’historique v10 ne contient que l’exercice, les répétitions, les métriques d’angle, la confiance des repères, la version du détecteur et la référence de consentement ; aucune image ou vidéo n’est conservée.

## Fichiers concernés

- `lib/services/pose_analysis.dart` : sélection des deux exercices, calcul d’angles, calibration de visibilité, lissage, machine à états et feedback explicable.
- `lib/services/camera_pose_validation_service.dart` et `android/app/src/main/kotlin/tn/esprit/projetmobile/MainActivity.kt` : flux NV21, canal natif et inférence ML Kit en mode stream.
- `lib/pages/workout/pose_analysis_page.dart` et `lib/pages/workout/exercice_detail_page.dart` : consentement, caméra, retour d’analyse, fallback manuel, sauvegarde choisie par l’utilisateur et historique.
- `lib/services/database_helper.dart` et `lib/services/database_migrations.dart` : migration v10 et sessions locales filtrées par propriétaire.
- `test/services/pose_analysis_test.dart`, `test/services/database_migrations_test.dart`, `test/services/feedback_persistence_test.dart` et `test/widgets/pose_analysis_page_test.dart` : comptage, seuils de confiance, migration, isolation par utilisateur et mode sans caméra.

## Vérifications exécutées

- `flutter analyze` : aucun problème signalé.
- `flutter test` : **118 tests réussis** (dont les tests ciblés Phase 3).
- `flutter build apk --debug` : réussi.
- `flutter run -d emulator-5554 --debug --no-resident` : installation et démarrage sur émulateur Android 16 réussis.
- `git diff --check` : réussi.

## Objectifs encore non validés

| Vérification demandée | État |
| --- | --- |
| Squat et curl, comptage complet, calibration et feedback | Implémentés ; règles et cas limites couverts par tests unitaires |
| Mode sans caméra | Implémenté ; test widget réussi |
| Validation sur plusieurs appareils | Non exécutée |
| Variété de morphologies, angles de caméra, éclairages et vêtements | Non évaluée |
| Erreur de comptage, latence p50/p95, FPS réel, chauffe et batterie | Non mesurés |
| Validation des consignes par un coach qualifié | Non exécutée |

Le lancement sur émulateur confirme le démarrage de l’application, pas le fonctionnement réel de la caméra ni la justesse des répétitions. La détection repose sur un seul corps saillant et une vue de profil recommandée ; elle ne détecte pas explicitement plusieurs personnes. Les seuils d’angle sont des heuristiques du prototype, non des valeurs universelles ou médicalement validées.

## Décision de phase

L’objectif d’implémentation du MVP et du fallback manuel est atteint. L’objectif complet de validation expérimentale multi-appareils n’est **pas** atteint. Avant toute extension ou usage de coaching comme fonctionnalité fiable, réaliser le protocole sur plusieurs appareils et conditions, mesurer les métriques listées ci-dessus et faire relire les consignes par un coach. Aucune Phase 4 n’est commencée dans ce rapport.
