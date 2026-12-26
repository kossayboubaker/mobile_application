# SPORT ENERGY — RÈGLE OBLIGATOIRE DE DÉVELOPPEMENT ET DE TEST SUR TÉLÉPHONE PHYSIQUE

> Règle fournie par le propriétaire du projet. Elle est **opposable** : toute
> tâche suit la boucle §5 et se termine par un rapport §6. Procédure technique
> détaillée : `docs/ANDROID_DEVICE_TESTING.md`.

## 1. MÉTHODE DE DÉVELOPPEMENT

Je souhaite un développement progressif, avec validation réelle après chaque tâche.

Ne développe pas toutes les fonctionnalités en une seule fois.

Commence par un premier parcours complet avec une seule vidéo Pinterest dont les droits d'hébergement sont vérifiés.

Le parcours doit être :

1. Ajouter une URL Pinterest.
2. Récupérer les métadonnées.
3. Vérifier les autorisations.
4. Importer la vidéo si son hébergement est autorisé.
5. Stocker le fichier dans Backblaze B2.
6. Enregistrer ses métadonnées dans MongoDB.
7. Récupérer la vidéo depuis l'application.
8. Lire la vidéo dans Flutter sur mon téléphone Android.

Une fois ce parcours fonctionnel, généraliser progressivement aux autres vidéos.

Ne pas lancer une migration massive avant cette validation.

## 2. TEST OBLIGATOIRE APRÈS CHAQUE TÂCHE

Mon téléphone Android est déjà physiquement branché à mon ordinateur via USB, avec le débogage USB activé.

Après chaque tâche terminée, tu dois :

1. Vérifier que le téléphone est toujours détecté.
2. Construire la nouvelle version Flutter.
3. Installer ou mettre à jour l'application sur le téléphone.
4. Démarrer les services backend nécessaires.
5. Tester la fonctionnalité qui vient d'être développée.
6. Vérifier les logs Flutter et Android.
7. Corriger les erreurs détectées.
8. Recommencer les tests après correction.
9. Confirmer le résultat avant de commencer la tâche suivante.

Commandes de référence :

```
adb devices
flutter devices
flutter doctor -v
flutter analyze
flutter test
```

Pour le déploiement :

```
flutter build apk --debug
```

Installer ensuite l'APK sur le téléphone détecté avec ADB.

Adapter les commandes aux scripts et à l'architecture existants.

## 3. TESTS FONCTIONNELS SUR LE TÉLÉPHONE

Ne te limite pas à vérifier que l'application s'ouvre.

Tester réellement le parcours utilisateur concerné :

- Navigation.
- Affichage des écrans.
- Connexion au backend.
- Récupération des données MongoDB via FastAPI.
- Chargement des miniatures.
- Lecture des vidéos Backblaze B2.
- Affichage des vidéos Pinterest externes.
- Gestion des erreurs.
- Chargement et fluidité.
- Compatibilité avec les fonctionnalités déjà existantes.

Vérifier également que les modifications n'ont pas cassé les fonctionnalités précédemment validées.

## 4. ENVIRONNEMENT ET ACCÈS USB

Avant de commencer les développements, vérifier réellement :

```
adb devices
flutter devices
```

Si mon téléphone est accessible depuis l'environnement de travail, utiliser directement cet appareil pour les tests.

Si TRAE Cloud ne peut pas accéder au téléphone connecté à mon ordinateur :

- Ne pas prétendre que les tests physiques ont été exécutés.
- Identifier la limitation.
- Préparer une passerelle locale sécurisée ou utiliser l'environnement TRAE local avec ADB.
- Me demander uniquement les interventions nécessaires sur mon PC.
- Reprendre les tests physiques dès que l'accès est disponible.

Ne jamais considérer un test sur émulateur comme un test sur téléphone physique.

## 5. RÈGLE DE VALIDATION ENTRE LES TÂCHES

Adopter obligatoirement cette boucle :

DÉVELOPPEMENT → TESTS AUTOMATISÉS → INSTALLATION SUR TÉLÉPHONE → TEST PHYSIQUE → CORRECTIONS → VALIDATION → COMMIT → PUSH.

Ne pas commencer la tâche suivante tant que la tâche actuelle n'a pas été validée ou que son blocage n'a pas été clairement identifié.

Ne pas masquer les échecs de tests.

## 6. RAPPORT APRÈS CHAQUE TÂCHE

Fournir systématiquement :

- Nom de la tâche terminée.
- Modifications effectuées.
- Fichiers modifiés.
- Résultats des tests backend.
- Résultats de Flutter Analyze.
- Résultats de Flutter Test.
- Détection du téléphone par ADB.
- Nom ou modèle de l'appareil détecté, si disponible.
- Version APK installée.
- Tests réellement réalisés sur le téléphone.
- Bugs détectés et corrigés.
- Résultat final : validé ou bloqué.
- Hash du commit.
- Confirmation du push sur `origin/version_cloud`.

## 7. GESTION GIT

Travailler exclusivement sur `version_cloud`.

Après chaque tâche validée :

- Vérifier les modifications.
- Vérifier les secrets.
- Créer un commit clair.
- Pousser sur `origin/version_cloud`.

Ne jamais modifier `main`.
Ne jamais effectuer de force push.
Ne jamais écraser les modifications existantes.

## INSTRUCTION FINALE

Je veux suivre le développement de Sport Energy sur mon véritable téléphone Android, et pas uniquement dans un environnement Cloud ou un émulateur.

Chaque fonctionnalité doit être développée, testée, installée et vérifiée sur le téléphone avant de passer à la suivante, dès lors que l'accès physique est disponible.

Commence par vérifier la connexion USB et ADB, puis réalise le premier parcours complet d'une vidéo Pinterest autorisée jusqu'à sa lecture dans Sport Energy.

Après validation, continue progressivement avec les autres fonctionnalités.
