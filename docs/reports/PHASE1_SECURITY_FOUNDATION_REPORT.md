# Rapport — Phase 1 : sécurité et fondations P0

## Statut

La Phase 1 a traité les changements indépendants et réversibles prévus : suppression des secrets IA du client, retrait de la signature JWT locale, validation des mesures, remontée des erreurs d'écriture, amélioration des migrations SQLite et ajout d'un contrôle de secrets local/CI.

La Phase 1 s'arrête ici. Aucun dataset n'a été téléchargé, aucune clé n'a été révoquée, aucune base n'a été chiffrée ou migrée vers un backend, et aucune fonctionnalité produit n'a été commencée. Les choix nécessitant une politique produit ou une opération irréversible restent ouverts.

## Preuves et validations

- `flutter analyze` : réussi, aucun problème signalé.
- `flutter test` : **90 tests réussis**.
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
- `AuthService` maintient maintenant une session locale temporaire sans jeton JWT signé côté client. Cela ne constitue **pas** une authentification serveur : les rôles et gardes restent contrôlés par le client et ne sont pas une frontière d'autorisation fiable.
- Les appels IA directs depuis Flutter et la transmission des clés fournisseur via `--dart-define` ont été retirés. `GroqService` passe par le wrapper proxy ; les messages hors ligne ne prétendent plus que des requêtes sont mises en file si elles ne le sont pas.
- Le lanceur conserve uniquement les paramètres Supabase destinés au client. Les Edge Functions existantes et leurs contrôles d'accès/quota n'ont pas été modifiés ; ils restent à auditer et à sécuriser avant une mise en production.

## Données personnelles et de santé

| Catégorie observée | Stockage/traitement constaté | Limite constatée |
|---|---|---|
| Identité, courriel, rôle et hash du mot de passe | Table SQLite locale `users`; mots de passe hachés avec BCrypt | Le fichier SQLite n'est pas chiffré par les changements de cette phase. |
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
- Ajout de l'ADR `docs/decisions/ADR-001-backend-authentication.md`, qui compare Supabase géré, une API dédiée et Firebase sans autoriser de migration.

## Chiffrement local : options et migration proposée

1. **SQLCipher via un plugin SQLite compatible** : chiffre la base entière, mais impose de vérifier la prise en charge Android/iOS/desktop, le stockage de clé dans le coffre sécurisé de la plateforme et la compatibilité avec les migrations et outils SQLite actuels.
2. **Chiffrement applicatif des seuls champs** : peut compléter la protection, mais impose de revoir les lectures, recherches, index et migrations ; le fichier et les champs non chiffrés restent exposés.
3. **Stockage sécurisé de clé seul** : protège la clé, pas le fichier SQLite ; ce n'est pas un chiffrement de base.

Avant toute migration : valider les plateformes, effectuer une sauvegarde vérifiable et protégée, tester la conversion sur une copie représentative, comparer les comptes de lignes et l'intégrité, prévoir espace disque et reprise, puis conserver un chemin de retour approuvé. Aucune sauvegarde ou conversion n'a été effectuée.

## Points restant à décider ou traiter

1. Révoquer/renouveler la clé fournisseur privée locale si elle a pu être exposée ; confirmer après l'opération.
2. L'orientation Supabase + FastAPI a été choisie ; préciser les responsabilités de chaque composant, le marché, l'échelle et le budget. Aucune adoption technique ni migration n'est engagée.
3. Décider du bootstrap de l'administrateur par défaut avant déploiement. La création actuelle d'un compte admin par défaut ne doit pas servir de mécanisme de production.
4. Définir la politique d'export, consentement, rétention et suppression, puis corriger la purge des données associées en respectant cette politique.
5. Approuver séparément la stratégie de sauvegarde/chiffrement SQLite avant toute migration.
6. Vérifier les contrôles d'authentification, d'autorisation et de quotas des Edge Functions.
7. Ajouter des tests de migration couvrant les versions historiques v1→v8 avant une mise à jour de base en production.

## Retour arrière

- Les changements Dart, scripts, documentation et CI peuvent être annulés par un retour ciblé des seuls fichiers de Phase 1. Aucun commit n'a été créé.
- La migration SQLite ajoutée est additive : le retour du code ne supprime pas les colonnes ajoutées et ne détruit pas les données existantes.
- Aucune clé locale, base de production, donnée utilisateur ou historique Git n'a été modifié.

**Fin de Phase 1. Arrêt ici en attente des décisions et d'une approbation explicite avant toute phase suivante.**
