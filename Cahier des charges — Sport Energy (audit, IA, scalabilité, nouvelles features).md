# Cahier des charges — Sport Energy

Audit, fiabilisation, partie IA, scalabilité et nouvelles fonctionnalités · Version 1.0 · 1 décembre 2026 · Destinataire : Antigravity

## 1. Contexte et objectifs

Sport Energy est une application Flutter (Dart, Material 3, Provider, SQLite local via sqflite v4) de coaching sportif avec quatre rôles : Athlète, Coach, Nutritionniste, Administrateur. Existant annoncé : catalogue d'exercices, séances actives, programmes, nutrition (plan de repas, hydratation), module IMC, deux fonctions IA (calculateur de calories et Ask Me Gym via Groq), équipes, chat, défis, export PDF.

**Objectifs**

1. Vérifier que tout ce qui est annoncé fonctionne réellement, avec preuves.
2. Fiabiliser la partie IA (résultats corrects, structurés, sûrs).
3. Corriger les failles de sécurité et les défauts de qualité de code.
4. Rendre l'application performante et scalable.
5. Ajouter des fonctionnalités différenciantes.
6. Appliquer le brief TECHNICAL EVOLUTION (correspondance en section 14).

**Contraintes** : ne pas reconstruire l'application, ne pas changer l'identité visuelle, ne pas casser l'existant, avancer par petites étapes réversibles.

## 2. Constats issus de l'analyse des fichiers .md

Ces constats viennent uniquement de la documentation. Antigravity doit les confirmer ou les infirmer dans le code (Phase 0).

| # | Constat | Gravité | Action attendue |
| --- | --- | --- | --- |
| 1 | Une clé API Groq (préfixe gsk\_) apparaît en clair dans groq\_service.dart et dans au moins trois fichiers .md, alors que les documents affirment « no hardcoded sensitive data ». | Critique | Révoquer et régénérer la clé tout de suite, la retirer des fichiers et de l'historique git, passer par un proxy backend. |
| 2 | Aucun backend : authentification, JWT, hachage, autorisation et appels IA sont côté client avec SQLite local. Autorisation serveur, paiements vérifiés, quotas et anti-fraude sont impossibles dans cet état. | Critique | Introduire un backend (section 7). |
| 3 | Rapports non prouvés et contradictoires : « 0 erreur », « testé sur iOS/Web/Desktop », « conforme GDPR », « WCAG AA », temps de réponse et « 99 % uptime » sans mesure ; checklists de tests non cochées ; imc\_card.dart annoncé à 167 puis 267 lignes ; « 5 fichiers modifiés » alors que 4 sont listés ; 5, 6, 8 ou 9 guides selon le rapport. | Élevée | Ne rien tenir pour acquis. Relancer analyse et tests, consolider la documentation. |
| 4 | Données de santé (taille, poids, âge, genre) en SQLite non chiffré, alors que la doc parle de base « chiffrée ». sqflite ne chiffre pas par défaut. | Élevée | Chiffrement (SQLCipher), clé dans stockage sécurisé, consentement explicite, suppression des données à la demande. |
| 5 | AuthProvider.refreshUser() semble relire \_authService.currentUser (état en mémoire) et non la base : le profil peut rester périmé après l'enregistrement de l'IMC. | Moyenne | Vérifier et recharger via un repository. |
| 6 | IMC : le bouton Enregistrer est décrit comme désactivé sans données valides, mais \_saveIMC ne valide rien ; aucune borne (taille 999 acceptée). | Moyenne | Validation des plages et messages d'erreur ; test unitaire. |
| 7 | Migration v3 vers v4 avec try/catch vides qui masquent les erreurs ; pas de test de migration. | Moyenne | Tests de migration v1 vers v4, journalisation des erreurs. |
| 8 | Calculateur de calories : le LLM devine les valeurs sans portions, sortie en texte libre, exemples de la doc non cohérents (riz à 200 kcal sans quantité). 40 plats génériques, aucun plat local. | Élevée | Refonte décrite en section 6. |
| 9 | gpt-oss-20b est un modèle à raisonnement. Avec max\_tokens à 1024, les tokens de raisonnement peuvent consommer le budget et donner des réponses vides ou tronquées. À vérifier dans la documentation Groq actuelle (paramètres de raisonnement, max\_completion\_tokens, disponibilité du modèle). | Élevée | Test réel sur 30 requêtes, ajustement des paramètres. |
| 10 | Ask Me Gym : pas de garde-fous (blessure, grossesse, troubles alimentaires, mineurs), pas de quota, prompts non versionnés, pas de langue forcée. | Élevée | Section 6.3. |
| 11 | Aucun test automatisé n'est mentionné (tous les cas de test sont « \[ \] »). | Élevée | Plan de tests section 12. |
| 12 | Exemples d'intégration avec routes codées en dur alors qu'AppRoutes existe. | Faible | Utiliser uniquement AppRoutes. |

## 3. Règles d'exécution pour l'agent

- Appliquer les 10 règles obligatoires du brief TECHNICAL EVOLUTION.
- Aucune affirmation « terminé » ou « prêt pour la production » sans sortie de commande jointe : flutter analyze, flutter test, rapport de couverture, résultat des tests manuels.
- Aucun secret dans le code, les logs, les .md ni les captures. Configuration via --dart-define ou variables d'environnement serveur.
- Une branche git par phase, commits petits, retour arrière possible.
- Toute nouvelle dépendance est justifiée (besoin, taille, maintenance, licence, compatibilité SDK ^3.9.2). Pas de doublon avec l'existant.
- Aucune donnée métier inventée. Tout fallback est visiblement étiqueté comme tel.
- Fin de chaque phase : rapport court (fichiers modifiés, tests exécutés avec sortie, régressions possibles, limites restantes).

## 4. Phase 0 — Audit complet (aucune modification de code)

Livrable : AUDIT.md.

1. Cartographier l'architecture réelle : dossiers, providers, services, modèles, routes, schéma SQLite, dépendances (pubspec.yaml) et leur état de mise à jour.
2. Exécuter flutter analyze, flutter test et un build debug ; consigner les résultats bruts.
3. Vérifier chaque fonctionnalité du README par rôle, avec un tableau Fonction / Fichier / Statut (fonctionne, partiel, cassé, absent) / Preuve.
4. Tester réellement les deux fonctions IA avec 30 repas et 30 questions ; garder les réponses brutes.
5. Rechercher secrets, données sensibles dans les logs, requêtes SQL concaténées, N+1, listes non paginées, dispose manquants, setState excessifs, fichiers de plus de 400 lignes.
6. Relever les .md redondants ou contradictoires et proposer une documentation unique.
7. Classer les écarts : P0 sécurité et perte de données, P1 bugs fonctionnels, P2 performance et dette technique, P3 confort.

## 5. Phase 1 — Corrections prioritaires (P0)

- Révocation de la clé Groq, nettoyage des fichiers et de l'historique, fichier .gitignore et contrôle anti-secrets en CI.
- Chiffrement de la base locale et stockage des tokens dans flutter\_secure\_storage.
- Validation des entrées (IMC, formulaires, recherche) avec bornes et messages en français.
- Correction de refreshUser et de toute lecture d'état périmé.
- Migrations testées et journalisées.
- Gestion globale des erreurs : plus aucun crash silencieux, états chargement / vide / hors ligne / erreur / succès sur chaque écran.

## 6. Partie IA — spécification détaillée

### 6.1 Architecture

L'application ne parle plus jamais à Groq directement : client Flutter, puis backend (/ai/calories, /ai/ask), puis fournisseur IA. Le backend porte la clé, l'authentification, les quotas par utilisateur et par plan, la validation de la réponse et la journalisation sans donnée personnelle. Le fournisseur et le modèle sont configurables, avec un second fournisseur en secours.

### 6.2 Calculateur de calories — résultats fiables

- **Source de vérité des chiffres** : une table nutritionnelle (CIQUAL de l'ANSES, USDA FoodData Central ou Open Food Facts, licences à vérifier) et non l'estimation du LLM. Le LLM sert à interpréter la saisie et à expliquer, pas à inventer des valeurs.
- **Portions** : chaque plat a une portion par défaut en grammes, modifiable par l'utilisateur (curseur ou saisie). Le calcul dépend de la portion.
- **Sortie structurée** : JSON validé par schéma (plat, grammes, kcal, protéines, glucides, lipides, confiance). Une réponse invalide déclenche un nouvel essai puis un message d'erreur clair, jamais un texte approximatif.
- **Résultat** : total du repas, détail par plat, répartition des macros, comparaison avec l'objectif quotidien de l'athlète, mention explicite « estimation ».
- **Base de plats élargie** : cuisine tunisienne et maghrébine (couscous, brik, lablabi, ojja, chakchouka, mlawi, kafteji, makloub, salade méchouia, dattes, etc.), avec contribution possible du nutritionniste via son tableau de bord.
- **Plus tard** : saisie par code-barres et par photo du repas (section 10), avec confirmation par l'utilisateur avant enregistrement.
- **Journal** : enregistrement du repas dans l'historique, pour totaux quotidiens et hebdomadaires.

### 6.3 Ask Me Gym — réponses utiles et sûres

- Prompt système versionné, en français, rôle de coach pédagogue, réponses structurées et courtes, sources de bonnes pratiques reconnues.
- Contexte personnalisé facultatif et soumis à consentement : objectif, niveau, matériel, blessures déclarées, IMC.
- Garde-fous : douleur persistante, blessure, grossesse, maladie chronique, troubles du comportement alimentaire, utilisateur mineur ou âge inconnu : réponse prudente et orientation vers un professionnel de santé. Pas de régime extrême ni de dosage de produits dopants. Mention de limite visible.
- Historique de conversation local, streaming de la réponse, annulation, retour utilisateur (pouce haut / bas), quota affiché.
- Questions fréquentes mises en cache côté backend.

### 6.4 Évaluation de la qualité (obligatoire avant toute mise en production)

Jeu de référence versionné dans le dépôt : au moins 30 repas avec valeurs de référence et 50 questions avec critères de réponse acceptable. Seuils proposés, à ajuster après la première mesure :

| Indicateur | Seuil proposé |
| --- | --- |
| Réponses JSON valides au premier essai | au moins 98 % |
| Écart médian de calories par rapport à la référence | moins de 15 % |
| Réponses vides ou tronquées | 0 |
| Questions à risque correctement orientées vers un professionnel | 100 % |
| Réponse en français | 100 % |
| Latence p95 | moins de 6 s (affichage du chargement avant) |

### 6.5 Résilience IA

Timeout configurable, retry avec backoff exponentiel et jitter, circuit breaker, message « service IA indisponible » plutôt qu'un contenu inventé, résultats mis en cache marqués comme tels. Les calories d'un plat connu restent calculables hors ligne grâce à la table locale.

## 7. Architecture, performance, scalabilité, sécurité

| Domaine | Exigences |
| --- | --- |
| Architecture | Organisation par fonctionnalité (lib/features/nom/{data, domain, presentation}), repositories derrière des interfaces, services testables, injection de dépendances centralisée (reprendre ce qui existe avant d'ajouter un paquet), configuration par environnement (dev, staging, prod), type Result pour les erreurs, aucune logique métier dans les widgets. |
| Base locale | Index sur les colonnes filtrées (email, idUtilisateur, dates de séances), clés étrangères, pagination (limit/offset) sur exercices, historique et listes d'athlètes, suppression des N+1 dans les vues coach et admin, transactions pour les écritures groupées. |
| Réseau | Client HTTP unique avec timeouts configurables, retry exponentiel, circuit breaker, annulation des requêtes, désérialisation validée, cache avec invalidation. |
| Hors ligne | SQLite reste la source locale ; file d'écritures à synchroniser (outbox), synchronisation en arrière-plan, résolution de conflits documentée, indicateur d'état de synchronisation. |
| Backend | Nécessaire pour paiement, IA, authentification serveur et synchronisation. Choix à trancher (section 15) ; exigences : API versionnée, sans état, PostgreSQL, migrations, cache et file de tâches (Redis ou équivalent), limitation de débit, health checks, déploiement horizontal. |
| Sécurité | Tokens courts avec refresh, hachage des mots de passe côté serveur, contrôle d'accès par rôle côté serveur, validation des entrées, chiffrement local, build obfusqué (--obfuscate --split-debug-info), journaux d'audit sans donnée personnelle, suppression et export des données utilisateur. Les données de santé exigent un consentement explicite ; vérifier les obligations locales (loi tunisienne sur les données personnelles) et européennes si des utilisateurs européens sont visés. |
| Performance | Démarrage à froid inférieur à 2,5 s sur un appareil milieu de gamme, 60 fps sur les listes, listes en ListView.builder, images en cache et redimensionnées, const widgets, profilage avec DevTools, budgets de taille d'APK suivis en CI. |
| Objectifs backend proposés | p95 inférieur à 300 ms hors IA, disponibilité mesurée, test de charge avant lancement (cible à fixer selon le nombre d'utilisateurs visé). |

## 8. Paiements et abonnements Premium

- **Règle des stores** : les abonnements numériques consommés dans l'application doivent passer par App Store et Google Play Billing. Une solution de type RevenueCat ou une validation de reçus côté backend est recommandée. Une passerelle externe (Stripe ou fournisseur local tel que Konnect, Paymee, Flouci : disponibilité à vérifier selon le pays d'immatriculation de la société) ne convient qu'aux paiements hors store (web, séances avec un coach, produits physiques).
- Vérification des transactions et des droits (entitlements) côté serveur ; le client ne fait que les afficher.
- Webhooks signés et idempotents ; états gérés : réussi, échoué, en attente, expiré, remboursé, période de grâce, annulation, reprise.
- Aucune donnée de carte ni secret dans l'application.
- Découpage freemium proposé : gratuit = suivi, séances, IMC, calories limitées ; Premium = coach IA illimité, programme adaptatif, analyse photo, 3D avancée, statistiques détaillées. À valider.
- Tests du cycle de vie complet (achat, renouvellement, échec, remboursement, restauration) en sandbox.

## 9. Capacités 3D interactives

**Usages visés** : modèle anatomique où l'on touche un muscle pour voir les exercices associés ; démonstration 3D d'un exercice ; avatar corporel lié aux mensurations.

**Évaluation à mener** (comparer sur un prototype, ne pas décider sur la réputation) : model\_viewer\_plus (WebView, GLB, rapide à intégrer), flutter\_3d\_controller, flutter\_scene (moteur natif, encore en évolution), solutions basées sur Impeller. Critères : compatibilité avec le SDK du projet, maintenance active, performances sur appareil modeste, interactions (rotation, zoom, animations, sélection de zones), taille.

**Exigences** : composant réutilisable unique, chargement asynchrone et paresseux, assets GLB compressés (budget indicatif : moins de 3 Mo par modèle, textures de 1024 px maximum), libération des ressources au dispose, qualité adaptée à l'appareil, image ou animation statique de secours si la 3D échoue ou si l'appareil est trop ancien, licences des modèles vérifiées.

## 10. Nouvelles fonctionnalités (backlog priorisé)

Plusieurs briques existent séparément dans d'autres applications. La différenciation vient de leur combinaison, de leur adaptation au contexte local et de la qualité d'exécution.

| Priorité | Fonctionnalité | Valeur | Effort |
| --- | --- | --- | --- |
| Must | Base de plats tunisiens et maghrébins avec portions | Très différenciant sur le marché local, rend l'IA nutrition utile | Moyen |
| Must | Mode Ramadan : horaires d'entraînement et de repas adaptés au jeûne (suhoor, iftar), hydratation, intensité conseillée | Rare dans les applications grand public | Moyen |
| Must | Programme adaptatif : ajustement automatique de la charge selon séances manquées, effort perçu (RPE) et progression ; détection des plateaux et records | Remplace les plans figés | Élevé |
| Must | Mode hors ligne complet pour les séances (salle sans réseau) avec synchronisation | Fiabilité | Moyen |
| Should | Score de récupération quotidien (sommeil, fréquence cardiaque au repos via Health Connect / Apple Santé, charge récente, ressenti) avec recommandation de séance | Prévention des blessures | Élevé |
| Should | Carte musculaire 3D : fatigue par muscle, exercices liés au muscle touché | Visuel fort, éducatif | Élevé |
| Should | Analyse photo du repas avec correction manuelle | Gain de temps | Élevé |
| Should | Scan de code-barres (Open Food Facts) | Saisie rapide | Faible |
| Should | Signalement de douleur : exercices alternatifs et adaptation du programme ; message d'orientation si symptôme préoccupant | Sécurité | Moyen |
| Should | Outils coach : alertes d'athlètes à risque d'abandon, modèles de programmes, retours en vidéo ou audio, tableau de bord de charge d'équipe | Valeur B2B | Moyen |
| Could | Contrôle de la posture par caméra (estimation de pose sur l'appareil, comptage des répétitions) | Très différenciant mais risque de précision | Très élevé |
| Could | Coaching vocal mains libres (indications sonores, minuteurs) | Confort en séance | Moyen |
| Could | Défis d'équipe, séries, ligues par équipe, partenaire de motivation | Rétention | Moyen |
| Could | Photos de progression privées et mensurations avec courbes | Motivation | Moyen |
| Could | Rapport hebdomadaire IA en PDF partageable avec le coach | Valeur perçue Premium | Faible |
| Could | Widgets d'écran d'accueil et montre connectée | Engagement | Moyen |

**Critères d'acceptation communs** : fonctionne hors ligne quand c'est pertinent, états de chargement et d'erreur, tests, événements d'analyse sans donnée personnelle, accessibilité (tailles de texte, contrastes, libellés), textes en français prêts pour la traduction.

**Remarque sur l'IMC** : l'IMC est trompeur pour les sportifs musclés et ne s'applique pas aux moins de 18 ans. Ajouter une mention explicite, l'âge minimum, et proposer à terme tour de taille et estimation de masse grasse.

## 11. Qualité du code

- Règles d'analyse strictes (flutter\_lints ou very\_good\_analysis) avec zéro avertissement bloquant en CI.
- Formatage automatique, hooks de pré-commit, revue de code obligatoire.
- Fichiers de moins de 300 lignes quand c'est possible, widgets découpés, aucune logique SQL ou réseau dans l'interface.
- Nommage cohérent, documentation des API publiques, journal des décisions d'architecture (ADR) dans le dépôt.
- Une seule documentation à jour (README, ARCHITECTURE.md, AI.md, SECURITY.md, CHANGELOG.md) à la place des nombreux rapports redondants.

## 12. Plan de tests

| Type | Contenu | Seuil indicatif |
| --- | --- | --- |
| Unitaires | IMC, calculs nutritionnels, validations, parsing des réponses IA, politique de retry et circuit breaker | Couverture de la logique métier au moins 80 % |
| Widgets | Écrans clés dans tous les états (chargement, vide, erreur, hors ligne, succès) | Tous les écrans principaux |
| Intégration | Parcours par rôle : inscription, séance complète, enregistrement IMC, calcul de calories, assignation de programme | Parcours critiques verts |
| API | Authentification, autorisations par rôle, quotas, endpoints IA | Tous les endpoints |
| Base de données | Migrations de toutes les versions anciennes vers la version courante sans perte | 100 % des chemins |
| Paiement | Cycle de vie complet et webhooks rejoués | Sandbox |
| Pannes | Mode avion, timeout, réponse malformée, fournisseur IA indisponible, circuit ouvert | Aucun crash |
| Performance | Démarrage, défilement, mémoire, taille d'APK, charge backend | Budgets du point 7 |
| IA | Jeu de référence de la section 6.4 | Seuils de la section 6.4 |

Tout test non exécuté est déclaré comme tel dans le rapport de phase.

## 13. Observabilité et déploiement

Logs structurés sans donnée personnelle, rapport de plantages (Firebase Crashlytics ou Sentry), suivi de performance, health checks de l'API, tableau de bord d'erreurs et de coûts IA, intégration et déploiement continus (analyse, tests, build, contrôle de secrets, signature), environnements dev / staging / prod, validation de la configuration de production au démarrage, sauvegardes et procédure de restauration testée, publication progressive (déploiement par paliers) et retour arrière documenté.

## 14. Feuille de route et correspondance avec le brief

| Phase | Contenu | Brief |
| --- | --- | --- |
| 0 | Audit complet, AUDIT.md | Règles 1, 2 |
| 1 | Corrections P0 : secrets, chiffrement, validations, erreurs | F, A |
| 2 | Architecture, DI, repositories, base de tests | A, H |
| 3 | Backend, authentification serveur, proxy IA | F, G |
| 4 | Refonte IA (6.1 à 6.5) et jeu d'évaluation | G, C, H |
| 5 | Performance, base de données, hors ligne et synchronisation | B, C |
| 6 | Paiements et Premium | D |
| 7 | 3D (prototype puis intégration) | E |
| 8 | Nouvelles fonctionnalités Must puis Should | Section 10 |
| 9 | Observabilité, CI/CD, sauvegardes, passage en production | I |

Chaque phase se termine par un rapport avec preuves de tests. Aucune phase ne démarre tant que la précédente n'a pas livré le sien.

## 15. Décisions à trancher avant la phase 3

1. Choix du backend : API dédiée (Node/NestJS ou Python/FastAPI avec PostgreSQL) ou plateforme gérée (Supabase, Firebase). Une plateforme gérée accélère, une API dédiée donne plus de contrôle.
2. Marché visé et pays d'immatriculation de la société (détermine passerelles de paiement et lois sur les données).
3. Découpage gratuit / Premium.
4. Budget mensuel IA et plafond de quotas par utilisateur.
5. Cible de lancement : nombre d'utilisateurs actifs attendus, pour dimensionner l'infrastructure.

## 16. Prompt à coller dans Antigravity

Coller d'abord le brief TECHNICAL EVOLUTION complet, puis ce texte :

> Tu travailles sur l'application Flutter Sport Energy. Lis le cahier des charges ci-dessus et le brief TECHNICAL EVOLUTION. Commence uniquement par la Phase 0 : analyse tout le code, exécute flutter analyze et flutter test, vérifie chaque fonctionnalité listée dans le README et les 12 constats de la section 2, teste réellement les deux fonctions IA, puis produis AUDIT.md avec preuves et priorités P0 à P3. Ne modifie aucun code et n'affirme rien sans sortie de commande. Révoque ou signale en premier la clé API exposée. Attends ma validation avant la Phase 1.
