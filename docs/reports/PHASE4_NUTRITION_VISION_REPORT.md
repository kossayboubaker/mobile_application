# Sport Energy — Phase 4 : Nutrition Vision

## Statut

**Le flux MVP est implémenté et les validations Flutter passent. La Phase 4
n’est pas validée pour une mise en production : les fonctions Supabase ne sont
pas déployées, les secrets ne sont pas configurés et la qualité du modèle n’a
pas été évaluée sur un jeu de photos annoté et consenti.**

## Fonctionnalités livrées

- L’écran Nutrition ouvre le flux photo. L’analyse cloud exige deux actions
  distinctes : consentir avant l’ouverture de la caméra, puis confirmer l’envoi
  de la photo capturée.
- L’image est temporaire, supprimée après analyse, annulation ou erreur de
  lecture. Le journal local ne stocke aucune photo.
- Le modèle de vision ne renvoie que des candidats, portions visuelles
  approximatives et confiance non calibrée. Les valeurs nutritionnelles ne
  viennent pas du modèle.
- L’utilisateur confirme les aliments, les portions et une entrée USDA FoodData
  Central ou Open Food Facts avant le calcul déterministe d’une fourchette.
  Une entrée nutritionnelle incomplète ne peut pas produire de total.
- La saisie sans photo reste disponible. Les noms de plats tunisiens sont des
  suggestions uniquement ; aucune composition nutritionnelle non vérifiée
  n’est inventée.
- Le journal affiche les analyses réellement enregistrées, filtrées par
  propriétaire, avec suppression propriétaire. Les anciens totaux et repas de
  démonstration ont été retirés de cet écran.
- La recherche de code-barres utilise Open Food Facts au lieu du résultat local
  fictif. Les nutriments manquants restent explicitement indisponibles.
- L’ancien écran de calcul IA redirige désormais vers le flux sourcé au lieu
  d’afficher une estimation générée par modèle.
- Les clés OpenRouter et USDA sont documentées comme secrets Supabase côté
  serveur uniquement.

## Fichiers concernés

- `lib/models/meal_analysis.dart` et `lib/services/meal_analysis_service.dart` :
  modèles validés, sources et calcul des fourchettes nutritionnelles.
- `lib/pages/diet/meal_photo_analysis_page.dart` :
  consentement, caméra, confirmation, recherche et saisie manuelle.
- `lib/pages/diet/meal_journal_page.dart`,
  `lib/pages/diet/barcode_scan_page.dart` et `lib/pages/diet/diet_page.dart` :
  journal local, recherche de produits et accès au flux.
- `lib/services/database_helper.dart` et
  `lib/services/database_migrations.dart` : migration v11, stockage des seuls
  résumés confirmés, modèle versionné et opérations filtrées par propriétaire.
- `supabase/functions/ai-meal-analysis/index.ts` et
  `supabase/functions/nutrition-search/index.ts` : fonctions serveur de vision
  et de recherche nutritionnelle.
- `.env.example` et `supabase/README.md` : séparation secrets Flutter / serveur
  et instructions de déploiement.
- `test/models/meal_analysis_test.dart`,
  `test/services/database_migrations_test.dart`,
  `test/services/feedback_persistence_test.dart` et
  `test/widgets/calories_calculator_page_test.dart` : calcul, validation,
  migration, séparation des propriétaires et navigation.

## Vérifications exécutées

- `flutter analyze` : aucun problème signalé.
- Tests Phase 4 ciblés : réussis.
- `flutter test` : **127 tests réussis**.
- `flutter build apk --debug` : réussi.
- `git diff --check` : réussi après les changements.
- `flutter run -d emulator-5554 --debug --no-resident` : installation et
  démarrage de l’application sur émulateur Android 16 réussis.
- Test widget du flux manuel sans photo : réussi.

Le runtime Deno n’est pas installé dans l’environnement, `npx` n’a pas abouti et
le démon Docker local n’est pas démarré ; les deux fonctions Edge n’ont donc pas
été compilées ou exécutées localement. Aucun déploiement, secret fournisseur,
appel réel à OpenRouter/USDA ou essai de caméra sur appareil physique n’a été
réalisé.

## Objectifs encore non validés

| Objectif | État |
| --- | --- |
| Photo → suggestions → confirmation utilisateur | Implémenté ; caméra simulée/réelle et fournisseur non testés |
| Calcul à partir de valeurs nutritionnelles sourcées | Implémenté ; données live non vérifiées |
| Portions et incertitude visibles | Fourchette affichée ; estimation visuelle non calibrée |
| Recettes tunisiennes avec compositions sourcées | Non réalisé ; noms seuls, sans macros vérifiées |
| Jeu d’évaluation photo annoté et consenti | Non constitué |
| Précision des aliments, portions et confiance | Non mesurée |
| Déploiement Supabase et configuration des secrets | À faire par l’opérateur du projet |
| Validation sur plusieurs appareils et conditions de capture | À faire |

Le build Android confirme la compilation, pas le fonctionnement de la caméra,
la disponibilité du modèle configuré, la couverture USDA des plats tunisiens,
ni la qualité de l’analyse. Les données communautaires Open Food Facts doivent
être vérifiées sur l’emballage. L’ancien proxy `ai-calories` demeure présent
pour compatibilité avec la file hors ligne historique ; le nouvel écran de
calculateur ne l’appelle plus.

## Décision de phase

Le flux MVP et le calcul nutritionnel sourcé sont implémentés. Les objectifs
d’évaluation du modèle, de profils de recettes locales vérifiés et de validation
sur appareils réels ne sont **pas** atteints. Ne pas commencer la Phase 5 avant
validation de ce rapport et décision explicite sur les éléments de validation
restants.
