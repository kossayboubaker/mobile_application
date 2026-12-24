# Rapport — Phase 1 : sécurité et fondations P0

## Statut

La Phase 1 a traité plusieurs changements indépendants et réversibles : suppression des secrets IA du client, retrait de la signature JWT locale, validation des mesures, remontée des erreurs d'écriture, migrations SQLite additives, contrôle de secrets local/CI, hachage BCrypt et raccordement des nouveaux comptes à Supabase Auth.

La Phase 1 reste incomplète. Aucun dataset n'a été téléchargé, aucune clé n'a été révoquée, aucune base n'a été chiffrée ou migrée vers un backend, aucun déploiement Supabase n'a été effectué et aucune fonctionnalité produit n'a été commencée. Les choix nécessitant une politique produit ou une opération opérateur restent ouverts.

## Preuves et validations

- Vérification actuelle : `flutter analyze --no-fatal-infos` sans erreur, avec 5 informations de style préexistantes dans `register_page.dart`.
- Vérification actuelle : `flutter test` — **138 tests réussis**.
- Vérification actuelle : `flutter build web`, `python scripts/check_secrets.py` et `git diff --check` réussis.
- La compilation/exécution des Edge Functions n'a pas été vérifiée : Deno n'est pas installé et le moteur Docker requis par Supabase CLI n'est pas disponible.
- `flutter build apk --debug` avait réussi lors d'une vérification précédente ; il n'a pas été relancé après le raccordement Supabase Auth.
- Les tests automatisés du navigateur n'ont pas été relancés pour ce suivi.
- `flutter build apk --debug` : réussi (`build/app/outputs/flutter-apk/app-debug.apk`).
- `python scripts/check_secrets.py` : réussi, aucune détection dans les fichiers suivis et non ignorés.
- `python -m unittest scripts.test_check_secrets` : **3 tests réussis**.
- `git diff --check` : réussi après les derniers ajustements.
- Le test SQLite ajouté vérifie l'ajout idempotent des colonnes de profil et la conservation d'un utilisateur existant. Il ne couvre pas encore tous les chemins historiques de migration v1→v8.

## Secrets et authentification

- Le fichier `.env` local existe, est ignoré par Git et n'est pas suivi. Une valeur de clé fournisseur privée y est renseignée ; aucune valeur n'est reproduite dans ce rapport. La clé publique/anon Supabase est également renseignée, mais ne doit pas être considérée comme un secret.
- La clé privée locale n'a pas été modifiée ni révoquée. Il faut la révoquer/renouveler depuis le tableau de bord du fournisseur si elle a été partagée ou exposée ailleurs.
- Dans l'historique Git local accessible, les recherches de formats de clés Groq (`gsk_…`), OpenRouter (`sk-or-…`) et de marqueurs de clé privée n'ont retourné aucun commit correspondant. Les recherches plus larges sur les noms de variables trouvent des exemples et références de configuration ; elles ne constituent pas une preuve d'absence dans les dépôts distants, journaux, branches non accessibles ou autres formats.
- Un secret JWT de développement prévisible était utilisé comme valeur de repli dans le client ; la signature JWT locale et cette valeur de repli ont été supprimées du code courant. L'historique existant n'a pas été réécrit.
- Les nouvelles inscriptions et connexions utilisent Supabase Auth lorsque le client est configuré. L'inscription locale est désactivée; l'authentification locale restante sert uniquement au mode développement et est bloquée en build de production. Les anciens comptes SQLite restent inchangés et ne sont pas importés.
- Les rôles affichés depuis Supabase proviennent de `app_metadata`; le rôle demandé à l'inscription est conservé dans `user_metadata` et n'accorde aucun droit. Les gardes Flutter ne sont pas une frontière d'autorisation : les politiques RLS et l'autorisation côté serveur restent à implémenter et vérifier.
- La demande de réinitialisation envoie maintenant un e-mail via Supabase Auth et la route `/reset-password` permet de changer le mot de passe. Le redirect URI exact doit être configuré dans Supabase et, si nécessaire, transmis par `SUPABASE_PASSWORD_RESET_REDIRECT`; le parcours distant n'a pas été testé.
- Les appels IA directs depuis Flutter et la transmission des clés fournisseur via `--dart-define` ont été retirés. `GroqService` passe par le wrapper proxy ; les messages hors ligne ne prétendent plus que des requêtes sont mises en file si elles ne le sont pas.
- Le lanceur conserve uniquement les paramètres Supabase destinés au client. Les quatre Edge Functions exigent maintenant une session vérifiée côté serveur et une origine Web explicitement autorisée ; les quotas par utilisateur ne sont pas encore implémentés et aucun déploiement distant n'a été effectué.

## Données personnelles et de santé

| Catégorie observée | Stockage/traitement constaté | Limite constatée |
|---|---|---|
| Identité, courriel, rôle et hash du mot de passe | Comptes historiques dans SQLite; nouveaux comptes via Supabase Auth; BCrypt et mise à niveau des anciens SHA-256 conservés pour le mode local de développement | Le fichier SQLite historique n'est pas chiffré; aucun import des comptes locaux n'est réalisé. |
| Taille, poids, âge, genre et IMC | `users` et `body_measurements` | Données de santé accessibles depuis le stockage local de l'application. |
| Douleurs et retours RPE/sommeil/ressenti | Tables `pain_reports` et `rpe_sessions` | Ces tables ne définissent pas de clé étrangère avec suppression en cascade vers `users`. |
| Notes d'entraîneur, affectations et préférences | Tables locales correspondantes | Les politiques d'accès reposent sur la logique de l'application locale. |

- Les recherches ciblées dans le code n'ont pas trouvé de parcours d'export utilisateur ni de flux explicite de consentement. Cela ne remplace pas une revue juridique et de la politique de confidentialité.
- La suppression actuellement exposée par `deleteUser` efface la ligne `users` seulement. Elle ne purge pas explicitement les mesures, retours douleur/RPE ou autres lignes liées ; certaines peuvent donc rester orphelines. Cette suppression n'a pas été élargie sans décision sur la rétention et l'effacement des données.
- La présence, le chiffrement et la politique de sauvegarde du stockage au niveau de l'appareil/OS n'ont pas été vérifiés. Aucun mécanisme de chiffrement SQLite applicatif n'a été ajouté.

## Changements livrés

- Suppression de la signature JWT locale et du secret de repli codé dans le client.
- Suppression des appels fournisseur IA directs et des clés IA de la documentation et du lanceur Flutter.
- Validation réutilisable des mesures IMC : valeurs finies et bornes de taille, poids et âge ; l'échec d'enregistrement est visible et ne produit plus de message de succès.
- Ajout de `database_migrations.dart` pour ajouter les colonnes de profil manquantes de manière idempotente ; suppression du masquage des erreurs sur l'écriture IMC.
- Ajout d'un scanner de secrets local et d'un workflow GitHub Actions, avec tests vérifiant que les valeurs détectées ne sont jamais affichées.
- Hachage BCrypt avec sel aléatoire pour les nouveaux mots de passe ; les empreintes SHA-256 historiques sont vérifiées puis remplacées par BCrypt au prochain login réussi.
- Suppression de la création automatique du superutilisateur connu pour les nouvelles bases. Les comptes déjà présents ne sont ni supprimés ni modifiés par ce changement.
- Protection des Edge Functions par vérification de session, configuration `verify_jwt = true`, CORS à liste blanche et validation des entrées pour les endpoints IA.
- Connexion/inscription Supabase Auth, récupération de mot de passe et changement du mot de passe après récupération; les rôles client sont lus depuis les métadonnées gérées par le serveur.
- Remplacement de l'identifiant de paiement fictif par l'identifiant de l'utilisateur connecté ; aucun identifiant de test fixe n'est envoyé.
- Ajout de l'ADR `docs/decisions/ADR-001-backend-authentication.md`, qui compare Supabase géré, une API dédiée et Firebase sans autoriser de migration.

## Chiffrement local : options et migration proposée

1. **SQLCipher via un plugin SQLite compatible** : chiffre la base entière, mais impose de vérifier la prise en charge Android/iOS/desktop, le stockage de clé dans le coffre sécurisé de la plateforme et la compatibilité avec les migrations et outils SQLite actuels.
2. **Chiffrement applicatif des seuls champs** : peut compléter la protection, mais impose de revoir les lectures, recherches, index et migrations ; le fichier et les champs non chiffrés restent exposés.
3. **Stockage sécurisé de clé seul** : protège la clé, pas le fichier SQLite ; ce n'est pas un chiffrement de base.

Avant toute migration : valider les plateformes, effectuer une sauvegarde vérifiable et protégée, tester la conversion sur une copie représentative, comparer les comptes de lignes et l'intégrité, prévoir espace disque et reprise, puis conserver un chemin de retour approuvé. Aucune sauvegarde ou conversion n'a été effectuée.

## Points restant à décider ou traiter

1. Révoquer/renouveler la clé fournisseur privée locale si elle a pu être exposée ; confirmer après l'opération.
2. L'orientation Supabase + FastAPI a été choisie ; préciser les responsabilités de chaque composant, le marché, l'échelle et le budget. Aucune adoption technique ni migration n'est engagée.
3. La politique de bootstrap est décidée : ne pas créer d'administrateur par défaut sur une nouvelle base et préserver les comptes existants. L'administration locale d'une base vierge nécessite encore un mécanisme d'approvisionnement approuvé ou un backend ; aucun secret client n'est utilisé pour contourner ce besoin.
4. Définir la politique d'export, consentement, rétention et suppression, puis corriger la purge des données associées en respectant cette politique.
5. Approuver séparément la stratégie de sauvegarde/chiffrement SQLite avant toute migration.
6. Exécuter les Edge Functions localement puis vérifier les contrôles d'authentification, l'autorisation/RLS et les quotas; les changements TypeScript récents ne sont pas compilés ni déployés.
7. Ajouter des tests de migration couvrant les versions historiques v1→v8 avant une mise à jour de base en production.
8. Configurer et tester l'URL de redirection Supabase Auth pour le parcours `/reset-password`, ainsi que les origines Web autorisées.

## Retour arrière

- Les changements Dart, scripts, documentation et CI peuvent être annulés par un retour ciblé des seuls fichiers de Phase 1. Aucun commit n'a été créé.
- La migration SQLite ajoutée est additive : le retour du code ne supprime pas les colonnes ajoutées et ne détruit pas les données existantes.
- Aucune clé locale, base de production, donnée utilisateur ou historique Git n'a été modifié.

La phase 1 n'est pas déclarée terminée : les autres risques et décisions listés ci-dessus restent ouverts. Aucune phase suivante ne doit commencer avant leur résolution et une approbation explicite.

## Suivi de corrections — 2026-12-23

Un contrôle ultérieur du code courant a révélé que la migration v12 remplaçait
les mots de passe bcrypt par des empreintes SHA-256 fondées sur des valeurs
publiques communes, sans correspondre au vérificateur bcrypt de connexion.
Cette réécriture a été supprimée. Un test SQLite vérifie qu'une mise à niveau
v11 vers v13 conserve des empreintes bcrypt utilisables. **Si une base a déjà
exécuté l'ancienne migration v12, le changement de code ne restaure pas les
empreintes originales** ; aucune base utilisateur n'a été inspectée ou modifiée
pendant ce suivi.

Le chemin de compatibilité `GroqService` route maintenant vers
`AiProxyService`, sans clé fournisseur côté Flutter. Le lanceur local et
`.env.example` ne transmettent plus de clé IA ; `supabase/README.md` documente
les clés comme secrets serveur. La création du compte administrateur local par
défaut a été supprimée pour les nouvelles bases, sans modifier les comptes déjà
stockés. L'authentification et l'autorisation locales restent non fiables pour
la production tant qu'elles ne sont pas imposées côté serveur.

Vérifications de ce suivi : `flutter analyze`, la suite Flutter complète
(133 tests), les tests du scanner de secrets, `python scripts/check_secrets.py`,
`flutter build web` et `git diff --check` ont réussi. Les fichiers requis par
SQLite Web (`sqflite_sw.js` et `sqlite3.wasm`) sont présents et versionnés.
L'écran de connexion a été rendu via le serveur Flutter Web ; le lancement par
le débogueur Chrome n'a pas abouti à cause d'une erreur de connexion DWDS et
n'est pas déclaré comme validé.

Vérifications du durcissement des mots de passe : tests ciblés BCrypt et
préservation des empreintes lors d'une migration SQLite réussis ; `flutter
build web` réussi ; inscription puis authentification automatique testées dans
Chrome avec succès. Après l'inscription, la page d'accueil a signalé que les
fonctionnalités dynamiques nécessitent une configuration Supabase, ce qui
demeure attendu en mode local non configuré. Le test Chrome automatisé a
expiré avec une erreur du runner DDC ; le parcours a donc été vérifié dans le
navigateur intégré plutôt que déclaré comme test automatisé réussi.
