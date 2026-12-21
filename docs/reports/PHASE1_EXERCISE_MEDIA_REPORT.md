# Sport Energy — Phase 1 : catalogue d'exercices, images et vidéos

## Statut

**Phase 1 visuelle : implémentée pour le catalogue d'exercices, les médias autorisés et les campagnes existantes.**

Le registre de campagnes structure les huit éléments déjà utilisés par le carrousel. Les routes CTA sont validées contre les routes déclarées par l'application. Les dates de publication/expiration restent `null`, car aucune source de calendrier n'existe dans le dépôt ; le filtrage temporel les prendra en charge lorsqu'elles seront fournies. Les illustrations du carrousel sont dessinées par Flutter et ne chargent pas d'image externe.

## Résultat intégré

- Le catalogue applicatif contient **958 fiches** dérivées des données déjà présentes ; trois fiches wger sans auteur de métadonnées ont été exclues.
- **40 images** sont intégrées avec licence et auteur explicites depuis les références média wger. Aucune image référencée par Free Exercise DB n'est utilisée.
- **89 vidéos** wger sont proposées en streaming avec auteur et licence CC BY-SA 4.0. Aucun fichier vidéo n'a été téléchargé.
- Le lecteur propose lecture/pause, progression, volume, vitesses 0,5× à 2×, plein écran et pause lors du passage en arrière-plan. Il garde la position pour une reprise manuelle et affiche un état d'erreur avec retry.
- Les fiches affichent les sources et licences. Les données absentes (durée d'entraînement, répétitions ou séries) restent absentes ; elles ne sont pas remplacées par des valeurs inventées.
- Le chargement du catalogue est local. Images et vidéos nécessitent une connexion ; aucun téléchargement hors ligne n'a été ajouté.
- Les huit campagnes ont un modèle typé, un rôle cible, une langue, un texte alternatif et des routes CTA. Les campagnes sans route/label valide n'affichent pas de CTA ; les campagnes hors période ne sont pas listées.
- Le carrousel ne réutilise plus `poster_strength.jpg`, dont les droits n'étaient pas documentés ; ses compositions restent des visuels Flutter.

## Fichiers concernés

- `scripts/prepare_datasets/export_exercise_media_catalog.py` : export filtré par source, attribution et licence.
- `scripts/prepare_datasets/test_export_exercise_media_catalog.py` : tests des filtres médias et des entrées sans attribution.
- `assets/data/exercise_catalog.json` : catalogue applicatif généré (environ 1,37 Mo).
- `lib/models/exercise_media.dart` et `lib/models/exercise.dart` : métadonnées de provenance par image/vidéo.
- `lib/services/exercise_catalog_repository.dart` : chargement et validation du catalogue.
- `lib/pages/workout/exercice_library_page.dart` et `lib/pages/workout/exercice_detail_page.dart` : recherche, filtres, médias et attribution.
- `lib/widgets/common/video_player_widget.dart` : contrôles et gestion du cycle de vie.
- `lib/models/campaign_poster.dart` et `lib/services/campaign_poster_repository.dart` : modèle et registre local de campagnes.
- `lib/widgets/common/sport_3d_poster_carousel.dart` : rendu visuel des campagnes.
- `lib/main.dart` : routes de campagnes alignées sur les constantes `AppRoutes`.
- `test/services/campaign_poster_repository_test.dart` et `test/widgets/campaign_routes_test.dart` : périodes, ciblage, CTA et routes enregistrées.
- `pubspec.yaml` : inclusion de l'asset Flutter.
- `docs/data/DATASET_LICENSES.md` : statut des licences et limites.

## Vérifications réellement exécutées

- `flutter analyze` : réussi, aucun problème signalé.
- `flutter test` : **97 tests réussis**.
- `flutter build apk --debug` : réussi.
- `python -m unittest discover -s scripts/prepare_datasets -v` : **7 tests réussis**.
- `python scripts/prepare_datasets/export_exercise_media_catalog.py` : 958 fiches, 40 images, 89 vidéos exportées ; trois fiches écartées faute d'attribution.
- Requêtes HEAD sur un exemple d'image et une vidéo retenus : **HTTP 200** pour les deux. Ce contrôle confirme l'accessibilité de ces deux URL, pas celle de toutes les ressources ni le rendu sur appareil.
- `git diff --check` : réussi.

## Limites et risques restant ouverts

- La licence CC BY-SA et l'attribution sont conservées. Le mainteneur wger confirme la création des vidéos par Goulart dans la [discussion #2597](https://github.com/wger-project/wger/discussions/2597), mais cela ne remplace pas une revue juridique distincte des droits à l'image/publicité.
- Le test d'interface ne lance pas un lecteur réel sur appareil ; les vitesses, le plein écran et la reprise après interruption restent à valider sur Android/iOS.
- Les instructions importées peuvent être en anglais. Le catalogue ne leur invente pas de traduction.
- Les campagnes sont encore des données locales statiques, sans CMS/backend. Les champs `imageUrl`/licence sont prévus dans le modèle mais aucune image de campagne indépendante n'est présente ; aucune date de publication ou d'expiration n'a été inventée.
- Les images/vidéos distantes ne sont pas disponibles hors ligne.

## Décision de phase

Les objectifs vérifiables de cette phase (catalogue, sous-ensemble média licencié, lecteur, registre de campagnes et CTA réels) passent les validations. Les limites ci-dessus restent visibles et documentées. Aucune phase suivante n'a été commencée ; le workflow impose d'attendre l'approbation explicite du rapport.
