# Sport Energy — Phase 2 : profil et mesures

## Statut

**Flux manuel et prototype caméra Android implémentés. La validation de compilation et les tests passent ; la précision de l’estimation reste à vérifier sur un appareil réel avant tout usage hors expérimental.**

La synchronisation Health Connect / Apple Health n’est pas activée. Aucune donnée santé n’est lue ou envoyée sans intégration et consentement explicites.

## Résultats intégrés

- Calcul déterministe de l’IMC à partir de la taille en centimètres et du poids en kilogrammes, avec validation des bornes et des valeurs non finies.
- Les nombres décimaux saisis avec une virgule sont acceptés.
- Les valeurs inhabituelles mais dans les bornes demandent une confirmation explicite des unités avant enregistrement.
- Les catégories adultes sont affichées seulement si l’âge connu est d’au moins 18 ans. L’IMC peut rester visible comme valeur calculée ; il n’est pas présenté comme diagnostic et ne distingue pas la composition corporelle.
- L’enregistrement du profil et de la mesure historique est atomique. Les mesures conservent date, source et état de validation.
- Les anciennes lignes sont migrées comme saisies manuelles non confirmées ; les nouvelles sont marquées comme saisies manuelles confirmées.
- L’historique réel affiche les valeurs, dates et sources ; l’utilisateur peut corriger une ligne, la supprimer après confirmation ou copier l’historique au format CSV.
- Le prototype caméra demande un consentement distinct, vérifie localement la posture Android avec ML Kit, puis demande quatre repères manuels sur une photo fixe : haut/bas d’une règle verticale de 100 cm et sommet du crâne/bas des pieds.
- La taille est calculée par ratio dans le même plan, une fourchette indicative reflète l’incertitude de pointage, et l’utilisateur doit confirmer puis revoir les valeurs avant toute sauvegarde. La photo temporaire est supprimée après annulation, erreur de pose ou fermeture.
- Les écrans ne simulent ni masse grasse, ni masse musculaire, ni intégration santé. Le prototype ne prétend pas mesurer le poids.

## Fichiers concernés

- `lib/models/body_measurement.dart` : validation, parsing localisé, calcul et interprétation adulte.
- `lib/services/database_helper.dart` et `lib/services/database_migrations.dart` : migration v9, provenance, validation, transaction d’enregistrement, correction et suppression par propriétaire.
- `lib/widgets/imc_card.dart` : saisie et confirmation d’unités inhabituelles.
- `lib/pages/profile/athlete_profile_page.dart` : affichage IMC et historique gérable/exportable.
- `lib/pages/profile/camera_height_estimate_page.dart` et `lib/services/camera_height_calibration.dart` : capture consentie, pointage de référence et estimation expérimentale.
- `lib/services/camera_pose_validation_service.dart`, `android/app/src/main/kotlin/tn/esprit/projetmobile/MainActivity.kt` et `android/app/build.gradle.kts` : validation de posture par le SDK Android ML Kit.
- `android/app/src/main/AndroidManifest.xml` et `pubspec.yaml` : permission caméra Android et plugin Flutter Camera.
- `lib/pages/progress/body_metrics_page.dart` : valeurs réelles, état vide, gestion d’erreur et limites des sources.
- `test/models/body_measurement_test.dart`, `test/services/body_measurements_test.dart`, `test/services/database_migrations_test.dart`, `test/services/camera_height_calibration_test.dart`, `test/widgets/camera_height_estimate_page_test.dart`, `test/models/imc_test.dart`, `test/models/imc_bounds_test.dart` et `test/widgets/workout_ui_test.dart` : calcul, validation, migration, calibration et consentement.

## Vérifications exécutées

- `flutter analyze` : réussi, aucun problème signalé.
- `flutter test` : **109 tests réussis**.
- `flutter build apk --debug` : réussi.
- `flutter run -d emulator-5554 --debug --no-resident` : installation et démarrage sur l’émulateur Android réussis.
- `git diff --check` : réussi.

## Limites et décisions requises

- Le prototype caméra est expérimental et Android uniquement. Il exige réellement la règle de 100 cm, le sujet et la règle dans le même plan, et le téléphone à environ 3 m face au mur. La fourchette reflète le pointage, pas une précision statistique ou médicale ; aucune validation de précision sur appareil réel n’a été exécutée.
- La caméra Flutter requiert Android API 24 ou ultérieure. Le détecteur ML Kit est intégré nativement à Android pour conserver le déploiement iOS 13 existant ; l’écran caméra reste masqué hors Android.
- Les sources de santé sont indisponibles dans cette version ; il n’y a ni autorisation demandée ni synchronisation en arrière-plan.
- L’export est un CSV copié dans le presse-papiers à l’action de l’utilisateur, pas un fichier écrit ou partagé automatiquement.
- Les limites d’entrée sont des garde-fous applicatifs, pas une validation médicale.

## Décision de phase

Les objectifs de calcul, validation, historique local, affichage prudent et prototype caméra calibré par référence manuelle sont implémentés. L’estimation reste hors usage réel jusqu’à un essai sur appareil Android avec le protocole indiqué. Le rapport a ensuite été approuvé explicitement ; la Phase 3 a été ouverte.
