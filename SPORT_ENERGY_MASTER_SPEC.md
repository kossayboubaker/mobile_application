# SPORT ENERGY --- Cahier des charges maître

## Évolution vers une plateforme Fitness intelligente, adaptative, 3D et analytique

**Version :** 2.0 --- 24 décembre 2026\
**Statut :** document de cadrage et plan d'exécution\
**Application cible :** Sport Energy\
**Stack cible demandée :** Flutter + Python FastAPI + MongoDB Atlas\
**Principe directeur :** préserver l'application existante, vérifier
avant de modifier, migrer progressivement et ne jamais inventer de
données ou de résultats.

------------------------------------------------------------------------

# 0. Décision de cadrage et règles non négociables

## 0.1 Vision produit

Sport Energy doit devenir une plateforme qui accompagne un athlète sur
tout son parcours : inscription, évaluation initiale, objectifs, plan
d'entraînement, nutrition, apprentissage des mouvements, suivi de
progression, accompagnement par des professionnels, préparation aux
compétitions, analyse et historique.

L'application doit adapter ses recommandations à la personne et à son
contexte. Deux athlètes ayant le même poids ou la même taille ne doivent
pas recevoir automatiquement le même programme : l'âge, le genre lorsque
pertinent, l'expérience, les objectifs, les antécédents déclarés, le
matériel disponible, les préférences alimentaires, les contraintes de
temps, le niveau de compétition et les données réelles de progression
comptent.

La plateforme combine : 1. Coaching sportif personnalisé et programmes
adaptatifs. 2. Nutrition personnalisée avec calculs fondés sur des
données nutritionnelles traçables. 3. Catalogue d'exercices illustré par
des vidéos autorisées et des modèles 3D utiles. 4. Computer Vision pour
analyser certains mouvements, progressivement et avec validation. 5. IA
conversationnelle spécialisée Sport Energy et contextualisée par
utilisateur. 6. Machine Learning pour analyser les tendances et produire
des estimations prudentes. 7. Anatomie 3D interactive et visualisation
pédagogique des muscles. 8. Historiques et Analytics avancés pour chaque
rôle. 9. Planning intelligent, détection d'absence, notifications et
coordination des professionnels. 10. Espace compétition et
accompagnement des athlètes professionnels. 11. Offre Freemium, puis
abonnement Premium avec paiement réel sécurisé lorsqu'il sera validé.

## 0.2 État technique de référence : à confirmer dans le dépôt

Les documents fournis décrivent une application Flutter déjà
substantielle, avec Provider, SQLite v11, Supabase Edge Functions, des
pages par rôle, `fl_chart`, `video_player`, `model_viewer_plus`, des
données CIQUAL et exercices dans `data/raw` et `data/processed`, et des
tests existants. L'audit transmis mentionne notamment 85 tests réussis
et un échec de verrouillage SQLite, ainsi que des fonctions présentes
mais partielles, démo ou orphelines.

**Ces résultats sont des constats documentaires datés, pas une preuve de
l'état actuel du dépôt.** L'agent doit les revérifier sur le commit
présent avant toute décision.

Une conversation de cadrage a également indiqué le choix souhaité de
Python FastAPI et MongoDB Atlas. Cela ne prouve pas qu'un backend
FastAPI complet soit déjà intégré. Le dépôt décrit dans l'audit utilise
encore SQLite et Supabase. L'agent doit donc établir la situation réelle
et préparer une migration contrôlée, sans remplacer aveuglément
l'existant.

## 0.3 Architecture cible proposée

``` text
Flutter mobile (Android / iOS)
  ├── UI, Provider et navigation existants
  ├── cache local / mode hors ligne SQLite
  ├── stockage sécurisé des tokens
  ├── caméra et inférence CV locale lorsque possible
  └── client API REST + SSE
          |
          | HTTPS / JWT
          v
Python FastAPI (backend principal)
  ├── Authentification, autorisation RBAC/ownership
  ├── Profils, mesures, objectifs et consentements
  ├── Programmes, séances, exercices et historique
  ├── Nutrition et plans de repas
  ├── IA / RAG / chatbot / quotas
  ├── ML inference et suivi des modèles
  ├── Notifications, planning et événements SSE
  ├── Paiements et webhooks (phase ultérieure)
  └── API versionnée / OpenAPI
          |
          +---- MongoDB Atlas (données centrales)
          +---- Redis / queue (uniquement si besoin démontré)
          +---- stockage objet privé (médias autorisés)
          +---- fournisseur IA (clés uniquement côté serveur)
          +---- SMTP / push provider
          +---- n8n (orchestration secondaire, facultative)
```

**Règle de migration :** SQLite ne doit pas être supprimé au début. Il
peut rester un cache local et une file d'attente hors ligne. Supabase et
ses Edge Functions ne doivent pas être retirés avant inventaire, export,
correspondance des données, tests de migration et validation humaine.
MongoDB Atlas devient la base centrale uniquement après migration
vérifiée.

## 0.4 Règles impératives pour l'agent

-   Ne pas reconstruire l'application depuis zéro.
-   Ne supprimer aucune page, route, rôle, table, service, donnée ou
    fonctionnalité sans preuve et approbation.
-   Ne pas modifier le code pendant la première phase d'audit.
-   Commencer par lire tous les fichiers Markdown fournis, le README,
    `pubspec.yaml`, le code, les tests, les assets, les scripts et la
    configuration.
-   Vérifier les faits dans le code : les documents peuvent être
    anciens, incomplets ou contradictoires.
-   Préserver l'identité visuelle Athletic Dark : noir/anthracite, vert
    lime/émeraude, surfaces profondes, contraste élevé.
-   Ne pas introduire de fausses données, de faux KPI, de faux
    historiques, de faux médias ou de faux résultats ML dans
    l'application réelle.
-   Les données de démonstration ne sont autorisées que dans un
    environnement de démonstration clairement isolé.
-   Ne jamais afficher une estimation comme une mesure certaine.
-   Aucun calcul déterministe (IMC, macros, calories d'une portion,
    angle, répétitions) ne doit être délégué au LLM.
-   Aucune clé API, secret, mot de passe, token ou chaîne MongoDB ne
    doit être placé dans Flutter, dans Git ou dans les logs.
-   Chaque phase doit être livrée avec rapport, preuves, tests, risques
    et liste des points non terminés.
-   Une branche Git par phase, commits petits, sauvegardes et
    possibilité de rollback.
-   Arrêter à la fin de chaque phase et attendre l'approbation explicite
    du propriétaire.

------------------------------------------------------------------------

# 1. Profils, rôles et parcours utilisateur

## 1.1 Rôles

Préserver les rôles existants et leurs noms internes après vérification
: - **Athlète** : profil, objectifs, programmes, séances, nutrition,
mesures, historique, chatbot, vidéos, CV et compétitions. - **Coach** :
création/assignation de programmes, suivi des athlètes autorisés,
calendrier, retours, alertes d'absence, charge et progression. -
**Nutritionniste** : profils nutritionnels autorisés, plans de repas,
analyse des apports, allergies/préférences, rendez-vous et suivi. -
**Administrateur** : gestion des comptes, rôles, catalogue,
professionnels, contenus, plans, paramètres, audit et statistiques
globales autorisées. - **Médecin / professionnel de santé** : rôle
nouveau proposé, à ajouter seulement après étude du modèle
d'autorisation. Accès strictement limité aux dossiers explicitement
partagés par l'athlète et aux données nécessaires à sa mission.
Vérification des qualifications, spécialité et statut professionnel
avant publication.

Ne pas confondre coach sportif, nutritionniste et médecin. Ils n'ont ni
les mêmes compétences ni les mêmes permissions.

## 1.2 Niveau de l'athlète

Le niveau doit être un attribut distinct du rôle : - Débutant. - Amateur
/ loisir. - Intermédiaire. - Avancé. - Professionnel / compétiteur.

Prévoir également le statut de compétition : - Non compétiteur. - En
préparation. - Saison active. - Compétition imminente. - Récupération
post-compétition.

Le niveau ne doit pas être déduit uniquement de l'âge, du poids ou de
l'ancienneté du compte. Il est déclaré, puis réévalué à partir de
l'expérience, des performances et de l'avis du coach si l'athlète le
permet.

## 1.3 Onboarding intelligent

Collecter progressivement, avec explication et consentement : - âge ou
tranche d'âge et date de naissance uniquement si nécessaire ; -
genre/sexe uniquement pour les équations ou parcours où cela est
pertinent, avec possibilité de ne pas répondre et indication de l'impact
sur l'estimation ; - taille, poids, unités, date et source de mesure ; -
objectifs : perte de poids, prise de masse, force, endurance, mobilité,
santé générale, maintien, préparation compétition ; - niveau et
expérience ; - disciplines : musculation, cardio, course, yoga,
mobilité, HIIT, sport collectif, etc. ; - jours disponibles, durée des
séances et horaires préférés ; - matériel disponible et lieu
d'entraînement ; - préférences alimentaires, habitudes, budget, cuisine
locale ; - allergies et intolérances, restrictions, aliments refusés ; -
blessures, douleurs ou limitations déclarées, sans diagnostic
automatique ; - sommeil, fatigue et ressenti facultatifs ; - accès
éventuel à un coach, nutritionniste ou professionnel de santé.

Chaque champ sensible doit avoir une finalité, une durée de conservation
et un consentement adaptés. Permettre modification, export et
suppression.

## 1.4 Profil et mesures corporelles

-   Poids : saisie manuelle, balance connectée si intégration prise en
    charge, ou synchronisation Health Connect / HealthKit avec
    autorisation.
-   Taille : saisie manuelle comme référence principale. Une estimation
    caméra ne peut être qu'expérimentale, calibrée, avec intervalle
    d'incertitude et confirmation manuelle.
-   Mensurations : tour de taille, hanches, poitrine, bras, cuisse,
    uniquement si l'utilisateur souhaite les suivre.
-   Composition corporelle : ne pas prétendre mesurer précisément le
    taux de graisse depuis une photo standard. Une balance
    impédancemètre reste elle-même une estimation avec limites.
-   IMC adulte : `poids_kg / (taille_m × taille_m)`. Afficher les
    limites : l'IMC ne distingue pas masse musculaire et masse grasse et
    peut être trompeur chez les sportifs musclés. Ne pas appliquer les
    seuils adultes aux mineurs.
-   Historiser chaque mesure avec `measuredAt`, unité, source, qualité,
    statut de confirmation et correction.
-   Détecter les erreurs d'unité et valeurs aberrantes, demander
    confirmation au lieu de corriger silencieusement.

**Important : un smartphone seul ne mesure pas le poids d'une
personne.** La Computer Vision ne doit jamais inventer poids, taille ou
masse grasse.

------------------------------------------------------------------------

# 2. Moteur de recommandation sportive et programmes adaptatifs

## 2.1 Génération d'un programme initial

À partir du profil validé, proposer un programme avec : - objectif et
durée ; - niveau, fréquence et durée des séances ; - discipline et type
de séance ; - exercices, séries, répétitions, repos, tempo et intensité
lorsque pertinents ; - muscles ciblés et secondaires ; - équipement
requis et alternatives ; - échauffement, retour au calme et mobilité ; -
consignes de sécurité et contre-indications générales ; - jours de repos
et récupération ; - explication des raisons de chaque recommandation.

Ne jamais générer un programme uniquement à partir du poids et de la
taille. Utiliser les données disponibles et afficher les informations
manquantes.

## 2.2 Adaptation continue

Le programme peut proposer une adaptation selon : - séances réalisées,
manquées ou interrompues ; - progression des charges et répétitions
réellement enregistrées ; - RPE / difficulté ressentie ; - fatigue,
sommeil et récupération déclarés ou autorisés ; - douleur signalée ; -
disponibilité et temps réel de l'athlète ; - matériel disponible ; -
objectif et échéance compétition.

Toute modification importante est présentée avec une explication et
confirmée par l'athlète ou le coach selon les permissions. Conserver la
version précédente et l'historique des changements.

## 2.3 Débutants et apprentissage

Pour un débutant : - parcours de découverte des disciplines ; -
vocabulaire simple et définitions ; - démonstrations vidéo/3D ; -
instructions étape par étape ; - exercices de base et progression
graduelle ; - explication du matériel ; - rappels sur échauffement,
repos, hydratation et technique ; - possibilité de demander un coach
humain.

Ne pas supposer qu'un utilisateur sait déjà réaliser un squat, un
développé couché, un mouvement de yoga ou un exercice de mobilité.

## 2.4 Programmes professionnels / compétition

Pour les compétiteurs : - calendrier des compétitions et échéances ; -
discipline, catégorie et objectifs déclarés ; - phases de préparation,
affûtage et récupération ; - suivi des performances et charges ; -
rappels spécifiques avant compétition ; - notification personnalisée de
soutien et félicitations ; - bilan post-compétition et retour à
l'entraînement ; - accès coach prioritaire si un contrat ou une offre le
prévoit.

Ne pas automatiser une perte de poids rapide, une déshydratation, une
coupe de poids ou un protocole médical. Les décisions à risque doivent
être renvoyées à des professionnels qualifiés.

------------------------------------------------------------------------

# 3. Nutrition intelligente et plans alimentaires

## 3.1 Profil nutritionnel

Prendre en compte : - objectif sportif ; - âge et contexte physiologique
; - taille, poids et évolution observée ; - fréquence et intensité
d'entraînement ; - habitudes, horaires, préférences et budget ; -
allergies et intolérances ; - régime choisi par l'utilisateur ; -
disponibilité des aliments ; - culture et plats tunisiens / maghrébins
; - consignes d'un nutritionniste autorisé.

Ne pas inférer religion, maladie ou restriction alimentaire à partir du
profil. L'utilisateur choisit lui-même les préférences qu'il souhaite
renseigner.

## 3.2 Calculs et sources

-   Les calories et macros sont calculées à partir d'une base
    nutritionnelle versionnée et de portions explicites.
-   Le LLM peut interpréter une demande, proposer une recette ou
    expliquer les résultats ; il ne doit pas inventer les chiffres
    nutritionnels.
-   Formule de portion : valeur par 100 g × portion en grammes / 100.
-   Stocker la source, l'identifiant de l'aliment, la version, la
    portion, l'unité, la date et la méthode de calcul.
-   Pour les plats composés, détailler les ingrédients et quantités, ou
    afficher une fourchette si la recette est inconnue.
-   L'utilisateur confirme les ingrédients et portions avant
    d'enregistrer un repas.
-   Afficher clairement les estimations et l'incertitude.

## 3.3 Plans de repas

Proposer : - plan journalier et hebdomadaire ; - petit-déjeuner,
déjeuner, dîner, collations ; - portions et substitutions ; - macros et
calories calculées ; - liste de courses ; - recettes, préparation et
conservation ; - adaptation aux horaires d'entraînement ; - suivi
d'adhérence sans culpabilisation ; - validation ou modification par
nutritionniste.

Inclure la cuisine locale : couscous, ojja, lablabi, brik, chakchouka,
mlawi, kafteji, salade méchouia, etc. Les recettes doivent avoir une
provenance et des portions documentées, pas des valeurs arbitraires.

## 3.4 Nutrition Vision et code-barres

Flux photo : 1. Consentement et capture. 2. Détection de candidats
aliments / plats. 3. Proposition de portion ou intervalle. 4. Correction
manuelle obligatoire. 5. Recherche des aliments dans la base. 6. Calcul
des macros à partir des données confirmées. 7. Affichage de la confiance
et des limites. 8. Enregistrement seulement après confirmation.

Le code-barres recherche un produit dans Open Food Facts ou une source
autorisée. Vérifier la complétude et la date de mise à jour du produit ;
les données communautaires peuvent être erronées.

## 3.5 Santé et limites

-   Ne pas produire de diagnostic, prescription, traitement, régime
    thérapeutique ou conseil médical.
-   En cas de maladie, grossesse, trouble alimentaire, allergie grave,
    symptômes préoccupants ou mineur, limiter les recommandations
    automatiques et orienter vers un professionnel qualifié.
-   Pas de régime extrême, de restriction dangereuse ou de promesse de
    transformation.
-   Le nutritionniste doit pouvoir corriger, valider et attribuer un
    plan dans son périmètre autorisé.

------------------------------------------------------------------------

# 4. Catalogue d'exercices, vidéos et contenu pédagogique

## 4.1 Fiche d'exercice

Chaque exercice peut contenir : - nom, alias, discipline et niveau ; -
groupe musculaire principal et secondaires ; - matériel ; - objectif et
bénéfices ; - position de départ ; - étapes d'exécution ; - respiration
; - tempo ; - erreurs fréquentes ; - consignes de sécurité ; - variantes
faciles / difficiles ; - exercices alternatifs ; - vidéo, vignette,
sous-titres et durée ; - animation 3D si un asset adapté existe ; -
prise en charge ou non de la Computer Vision.

## 4.2 Lecteur vidéo dans l'application

La vidéo doit s'ouvrir dans l'application Flutter, pas obligatoirement
dans un navigateur externe : - lecture, pause, reprise, progression ; -
plein écran ; - vitesse 0.5x, 0.75x, 1x, 1.25x, 1.5x, 2x si supportée
; - reprise après interruption ; - sous-titres ou explication écrite ; -
états loading, erreur, URL expirée, indisponible, retry ; - gestion du
cycle de vie et libération du contrôleur ; - cache / téléchargement hors
ligne uniquement si droits et infrastructure l'autorisent.

Utiliser `video_player` si la compatibilité avec le SDK réel du dépôt
est confirmée. Ne pas coder d'URL vidéo directement dans un widget.

## 4.3 Provenance et licences

Chaque média possède un registre : `assetId`, `sourceUrl`, `provider`,
`creator`, `license`, `attribution`, `commercialUseAllowed`,
`redistributionAllowed`, `downloadedAt`, `version`, `checksum`,
`approvalStatus`.

Ne pas aspirer des vidéos YouTube, TikTok, Instagram ou d'autres
plateformes sans autorisation explicite. Une vidéo publique n'est pas
automatiquement réutilisable.

Priorité commerciale : 1. vidéos produites par Sport Energy avec coachs
sous autorisation écrite ; 2. médias sous licence explicite compatible
avec l'usage ; 3. jeux de données de recherche uniquement pour
l'expérimentation si leurs conditions le permettent.

------------------------------------------------------------------------

# 5. Anatomie et objets 3D

L'image de référence fournie par le propriétaire représente un torse
anatomique musculaire rouge sur fond sombre. Elle sert à comprendre
l'intention visuelle, pas à être intégrée comme unique image finale.

## 5.1 Anatomie 3D interactive

-   véritable modèle humain 3D GLB/glTF ;
-   meshes musculaires séparés et nommés ;
-   vues antérieure, postérieure et latérales ;
-   rotation, zoom et recentrage ;
-   sélection tactile d'un muscle ;
-   surbrillance du muscle sélectionné ;
-   nom français/anglais, fonction, localisation ;
-   exercices qui ciblent ce muscle ;
-   muscles secondaires et précautions pédagogiques ;
-   animations uniquement si elles existent réellement dans le modèle ;
-   fallback 2D si l'appareil ne supporte pas correctement la 3D.

Le modèle doit être manipulable. Une image PNG ou une affiche ne doit
jamais être présentée comme une scène 3D.

## 5.2 Démonstration 3D d'exercice

Pour chaque mouvement retenu : - avatar / modèle 3D avec squelette et
articulation ; - animation réellement associée au mouvement ; - étapes
du mouvement ; - vue latérale / frontale si disponible ; - muscles
sollicités mis en évidence ; - vitesse de lecture et pause ; -
explication des phases.

Ne pas inventer une animation ou prétendre qu'un modèle anatomique
statique démontre un exercice.

## 5.3 Performance et droits

-   comparer `model_viewer_plus`, autres packages compatibles, WebView
    Three.js et solutions natives ;
-   valider sur appareil Android réel ;
-   budget indicatif de modèle optimisé : environ 3 Mo ou moins lorsque
    possible, textures raisonnables ;
-   chargement différé, cache et libération des ressources ;
-   vérifier licences des modèles, textures, animations et polices.

------------------------------------------------------------------------

# 6. Computer Vision --- analyse du mouvement

## 6.1 Fonctionnalités progressives

Commencer avec deux exercices : squat et curl biceps. Ajouter ensuite
push-up, shoulder press et autres mouvements après validation.

Pour chaque exercice pris en charge : - caméra avec consentement ; -
guide de placement du téléphone ; - contrôle de visibilité du corps,
éclairage, distance et angle ; - détection des landmarks ; - squelette
superposé au flux ; - phases du mouvement ; - comptage des répétitions
; - estimation du tempo et de l'amplitude ; - feedback explicable et
limité ; - récapitulatif de séance ; - historique et version du modèle.

## 6.2 Pipeline

``` text
Caméra Flutter
  -> contrôle qualité de l'image
  -> pose estimation (MediaPipe / modèle benchmarké)
  -> landmarks
  -> lissage temporel
  -> angles articulaires / caractéristiques
  -> machine à états (phases et répétitions)
  -> règles de feedback validées par coach
  -> résumé local
  -> synchronisation des métriques autorisées
```

La première version doit privilégier des règles biomécaniques simples et
mesurables. Un classifieur ML ne vient qu'après collecte d'un dataset
autorisé et annoté.

## 6.3 Sécurité et confidentialité

-   traitement sur appareil en priorité ;
-   ne pas téléverser la vidéo brute par défaut ;
-   consentement séparé, indicateur caméra, arrêt immédiat et
    suppression ;
-   si confiance faible, afficher « analyse indisponible » ;
-   ne pas dire qu'un mouvement est médicalement sûr ;
-   feedback sportif général, non médical ;
-   mode manuel disponible si la caméra échoue.

## 6.4 Évaluation

Séparer train/validation/test par personne, jamais par simple découpage
aléatoire des frames du même sujet.

Mesurer : - précision, rappel et F1 par exercice ; - erreur absolue du
nombre de répétitions ; - faux positifs et faux feedbacks ; - taux de
frames rejetées ; - latence p50/p95 ; - FPS, chauffe, batterie et
mémoire ; - résultats par angle, éclairage, morphologie, vêtements et
niveau.

Ne pas déployer un score technique global sans protocole et seuils
validés par coachs.

------------------------------------------------------------------------

# 7. Machine Learning --- prédiction et progression sur 6 et 12 mois

## 7.1 Objectif

Produire des projections de progression individualisées à partir des
données réelles collectées pendant le programme : poids, mensurations,
séances, charges, répétitions, adhérence, RPE et autres mesures
autorisées.

Les périodes proposées : - 4 semaines ; - 3 mois ; - 6 mois ; - 12 mois.

## 7.2 Ce qui peut être estimé

Selon la quantité et la qualité des données : - tendance du poids ; -
évolution de certaines mensurations ; - progression de charge ou de
répétitions sur un exercice ; - régularité et volume d'entraînement ; -
atteinte probable d'un objectif défini ; - scénarios de progression
(conservateur, central, optimiste) si justifiés.

Ne pas promettre une morphologie future exacte ni générer une photo «
avant/après » comme résultat scientifique. Ne pas extrapoler une courbe
sur un an à partir d'une seule mesure.

## 7.3 Approche ML

Étape 1 : baseline statistique interprétable (tendance, régression
robuste, moyenne mobile) et règles métier. Étape 2 : modèle supervisé
seulement si un volume suffisant de données longitudinales de qualité
existe. Étape 3 : validation temporelle, calibration et comparaison à
une baseline. Étape 4 : monitoring de dérive, recalibration et
versioning.

Chaque prédiction doit stocker : `predictionId`, `userId`,
`targetMetric`, `generatedAt`, `horizon`, `modelVersion`,
`featureWindow`, `pointEstimate`, `lowerBound`, `upperBound`,
`confidenceLabel`, `assumptions`, `actualOutcome`, `status`.

Afficher : - valeur observée et valeur projetée dans des styles
distincts ; - intervalle d'incertitude ; - date de dernière mesure ; -
nombre de points utilisés ; - facteurs qui influencent la projection ; -
mention « scénario indicatif, pas une garantie ».

Évaluer par MAE/RMSE et couverture des intervalles, avec séparation
temporelle par utilisateur. Ne pas utiliser les données d'un athlète
dans le test si elles ont servi à l'entraînement.

## 7.4 Garde-fous

-   pas de cible de poids extrême ;
-   pas de diagnostic ;
-   pas de recommandation automatique de perte de poids rapide ;
-   pour mineurs, grossesse, pathologie, trouble alimentaire ou contexte
    médical : ne pas utiliser le modèle général sans protocole
    spécialisé et validation professionnelle ;
-   l'athlète peut masquer ou supprimer les projections.

------------------------------------------------------------------------

# 8. AI Coach / chatbot Sport Energy

## 8.1 Périmètre

Le chatbot répond aux questions sur : - exercices, technique et matériel
; - organisation des séances ; - récupération et repos ; - nutrition
générale et lecture des macros ; - utilisation de l'application ; -
objectifs et progression ; - planning et séances assignées ; -
programmes et exercices compatibles ; - compétitions, préparation
générale et suivi.

Il adapte le ton et le niveau d'explication au profil et au niveau de
l'utilisateur, avec son consentement.

## 8.2 Contexte personnalisé

Récupérer uniquement les données nécessaires et autorisées : - niveau
; - objectif ; - programme actif ; - équipement ; - préférences ; -
historique pertinent ; - restrictions ou douleurs déclarées uniquement
si consenties.

Le chatbot doit expliquer quand il utilise le profil et permettre de
désactiver la personnalisation.

## 8.3 Architecture RAG

-   corpus documentaire versionné ;
-   fiches exercices validées ;
-   recommandations générales sourcées ;
-   base nutritionnelle ;
-   FAQ produit ;
-   règles de sécurité ;
-   recherche sémantique et filtres par rôle ;
-   citations / références dans les réponses lorsque disponibles ;
-   aucune donnée d'un autre utilisateur dans le contexte.

Les réponses doivent être validées par un schéma structuré avant
affichage. Ajouter quotas, limites de coût, timeout, retry, cache
prudent, journalisation sans contenu sensible et feedback utilisateur.

## 8.4 Garde-fous

En cas de douleur, blessure, grossesse, maladie, trouble alimentaire,
dopage, mineur ou demande de traitement : réponse prudente, pas de
diagnostic, orientation vers médecin ou professionnel qualifié. Le
chatbot ne remplace jamais un coach humain, un nutritionniste ou un
médecin.

------------------------------------------------------------------------

# 9. Planning, absences, rappels, SSE, SMTP et n8n

## 9.1 Planning central

Entités à gérer : - planning de l'athlète ; - planning du coach ; -
planning du nutritionniste ; - planning du médecin si rôle activé ; -
séance, rendez-vous, compétition, repos, échéance ; - fuseau horaire,
répétition, statut et rappel.

États d'une séance : `planned`, `reminded`, `started`, `completed`,
`missed`, `cancelled`, `rescheduled`, `excused`.

Ne pas considérer une absence comme un échec sans demander le contexte.
L'athlète peut indiquer indisponibilité, maladie, douleur, oubli ou
autre raison facultative.

## 9.2 Scénario de séance manquée

1.  La séance est planifiée.
2.  Un rappel configurable est envoyé avant l'heure.
3.  Si la séance démarre, le statut passe à `started`.
4.  Si elle est terminée, enregistrer durée, exercices, résultats et
    RPE.
5.  Si aucune activité n'est enregistrée après la fenêtre définie,
    marquer `missed` provisoirement.
6.  Demander à l'athlète de confirmer ou expliquer.
7.  Si absence confirmée, calculer des options de replanification sans
    empiler deux séances incompatibles.
8.  Proposer une séance réduite, déplacée ou un jour de repos selon les
    règles approuvées.
9.  Notifier le coach uniquement si l'athlète lui est lié et si le
    partage est autorisé.
10. Notifier un nutritionniste ou médecin seulement si une tâche ou un
    suivi le justifie.
11. Historiser chaque décision, notification et changement de planning.

## 9.3 Notifications

Canaux : - **SSE** : événements temps réel lorsque l'application est
ouverte/au premier plan ; reconnexion, heartbeat, reprise avec
`Last-Event-ID` ou curseur applicatif. - **Push mobile** : FCM/APNs pour
les notifications lorsque l'application est en arrière-plan ou fermée. -
**SMTP/email** : confirmations, rappels non urgents, rapports et
récupération de compte. - **In-app inbox** : historique, lu/non lu,
préférences et désactivation par catégorie.

SSE ne remplace pas les push mobiles. Ne jamais dépendre d'une connexion
SSE persistante pour réveiller une application fermée.

Événements possibles : `workout_reminder`, `workout_missed`,
`schedule_changed`, `coach_message`, `nutrition_plan_assigned`,
`appointment_reminder`, `competition_upcoming`,
`competition_congratulation`, `progress_summary`, `subscription_status`.

## 9.4 n8n : orchestration facultative

n8n peut orchestrer : - rappels planifiés ; - envoi email ; -
synchronisation de calendrier ; - génération de rapports hebdomadaires
; - escalade d'une absence après règles métier ; - notification de
compétition ; - tâches administratives.

Mais la logique métier, les autorisations, les calculs et l'état
canonique restent dans FastAPI/MongoDB. n8n ne doit pas être la seule
source de vérité.

Chaque webhook doit être authentifié, signé si possible, idempotent,
journalisé et rejouable sans double notification. Utiliser une
queue/retry et une dead-letter queue pour les échecs. Éviter d'envoyer
des données de santé à n8n si ce n'est pas nécessaire.

------------------------------------------------------------------------

# 10. Athlètes professionnels et compétitions

Créer un espace compétition : - profil sportif et discipline ; -
calendrier et fuseau horaire ; - compétition, lieu, catégorie, échéance
; - préparation assignée ; - coach responsable ; - jalons et objectifs
; - rappels ; - messages de soutien et félicitations ; - bilan
post-événement.

Exemples de notifications : - « Bonne compétition ce week-end. Toute
l'équipe Sport Energy est derrière toi. » - « Félicitations pour ta
participation. Pense à enregistrer ton bilan et ta récupération. »

Ne pas afficher publiquement les compétitions, résultats ou données
privées sans choix explicite de l'athlète.

------------------------------------------------------------------------

# 11. Analytics et historiques --- expérience Power BI

Les graphiques doivent répondre à une question métier et utiliser
uniquement des enregistrements réels.

## 11.1 Types de graphiques

  -----------------------------------------------------------------------
  Besoin                              Visualisation
  ----------------------------------- -----------------------------------
  Comparer des catégories             Bar chart / column chart

  Évolution dans le temps             Line chart / area chart

  Composition d'un total              Donut / pie avec peu de catégories,
                                      stacked bar

  Distribution                        Histogramme, box plot

  Relation entre deux mesures         Scatter / bubble

  Intensité et régularité             Heatmap / calendrier

  Étapes d'un parcours                Funnel uniquement si les étapes
                                      sont mesurées

  Contribution à une variation        Waterfall

  Comparaison multidimensionnelle     Radar avec dimensions comparables
                                      seulement

  Planning et échéances               Gantt / timeline

  Valeur clé et évolution             KPI + sparkline

  Détail exact                        Table / matrix
  -----------------------------------------------------------------------

Ne pas utiliser tous les types de chart juste pour les montrer. Un
graphique doit être justifié par les données et la question.

## 11.2 Analytics par rôle

**Athlète** - séances planifiées / réalisées / manquées ; - durée et
fréquence ; - progression des charges et répétitions ; - poids et
mensurations observés ; - nutrition et hydratation enregistrées ; -
régularité ; - objectifs atteints ; - projections clairement séparées
des observations.

**Coach** - athlètes suivis et autorisés ; - adhérence aux programmes
; - séances manquées ; - charge et RPE ; - progression par athlète ; -
alertes à examiner ; - calendrier d'équipe.

**Nutritionniste** - plans attribués et suivis ; - journaux alimentaires
confirmés ; - tendances nutritionnelles disponibles ; - adhérence
déclarée ; - rendez-vous et actions en attente.

**Médecin** - uniquement les indicateurs explicitement partagés et
nécessaires au suivi ; - historique avec dates et sources ; - aucun
accès global implicite.

**Administrateur** - comptes, rôles, utilisation des fonctionnalités ; -
qualité du catalogue ; - abonnements et événements de paiement agrégés
; - activité et santé technique du système ; - aucune exposition non
nécessaire des mesures corporelles individuelles.

## 11.3 Qualité analytique

Chaque KPI doit documenter : - formule ; - source exacte ; - unité ; -
grain temporel ; - période ; - filtres ; - rôle autorisé ; -
dénominateur ; - nombre d'enregistrements ; - limites.

Afficher « pas assez de données » au lieu de fabriquer une courbe.
Comparer des périodes de durée égale. Ne pas calculer un pourcentage
d'évolution si la période précédente est nulle ou absente.

Filtres : aujourd'hui, semaine, mois, année et plage personnalisée selon
la granularité disponible.

------------------------------------------------------------------------

# 12. Modèle de données cible MongoDB

Schéma logique indicatif, à adapter après audit des modèles et de la
migration. Utiliser des IDs stables, références explicites et index. Ne
pas créer des collections redondantes sans besoin.

Collections candidates : - `users` - `athlete_profiles` -
`professional_profiles` - `consents` - `body_measurements` - `goals` -
`exercise_catalog` - `exercise_media` - `muscle_groups` -
`training_programs` - `program_assignments` - `workout_sessions` -
`exercise_performances` - `pose_sessions` - `nutrition_foods` -
`recipes` - `meal_plans` - `meal_entries` - `meal_analyses` -
`hydration_logs` - `appointments` - `schedules` - `attendance_events` -
`competitions` - `notifications` - `notification_preferences` -
`chat_conversations` - `chat_messages` - `ai_feedback` -
`ml_predictions` - `model_registry` - `subscriptions` -
`payment_events` - `audit_logs` - `outbox_events`

## 12.1 Champs transverses

-   `_id` : ObjectId ou UUID stable, ne pas exposer les IDs internes
    sensibles.
-   `created_at`, `updated_at` : UTC ISO dates.
-   `user_id`, `tenant_id` si multi-organisation.
-   `source` / `source_version` pour données externes.
-   `consent_ref` si données sensibles.
-   `deleted_at` si suppression logique justifiée.
-   `schema_version` pour migrations.

## 12.2 Index et intégrité

Prévoir notamment : - `users.email` unique normalisé ; - index
`(user_id, measured_at)` sur mesures ; - index
`(athlete_id, scheduled_at, status)` sur séances/planning ; - index
`(coach_id, athlete_id)` sur relation coach-athlète ; - index
`(user_id, created_at)` sur historique ; - index TTL seulement pour
données temporaires, jamais pour historique sans politique claire ; -
contraintes métier et validation Pydantic côté API.

MongoDB ne remplace pas l'autorisation : chaque endpoint vérifie
l'identité, le rôle, la propriété et le consentement.

## 12.3 Backend FastAPI

-   PyMongo Async (éviter de démarrer un nouveau projet sur Motor
    déprécié).
-   FastAPI, Pydantic, JWT access/refresh, hash Argon2id ou bcrypt côté
    serveur.
-   routers versionnés `/api/v1/...`.
-   services métier, repositories, schemas, dependencies, tests.
-   lifespan pour initialiser/fermer MongoClient.
-   validation stricte et sérialisation ObjectId.
-   OpenAPI `/docs` protégé en production si nécessaire.
-   migrations/scripts idempotents.
-   pagination curseur pour listes volumineuses.
-   rate limiting, CORS strict, audit, observabilité, health/readiness
    checks.
-   secrets dans variables d'environnement ou gestionnaire de secrets.
-   stockage des médias séparé de MongoDB ; stocker les métadonnées et
    références.

------------------------------------------------------------------------

# 13. Freemium et paiement --- après la période gratuite

## 13.1 Première version

Lancer d'abord une offre gratuite clairement définie. La durée de six
mois est une hypothèse produit à confirmer, pas un déclencheur de débit
automatique.

-   L'utilisateur doit être informé de la durée de l'essai, du prix
    futur, de la date de facturation et des modalités d'annulation.
-   Aucun paiement sans consentement explicite et validation de
    transaction.
-   Prévoir un accès gratuit permanent minimal ou définir clairement les
    fonctionnalités disponibles après l'essai.
-   Ne pas simuler un paiement en production.

## 13.2 Proposition de séparation

**Gratuit** - profil et mesures manuelles ; - catalogue d'exercices de
base ; - séances et historique de base ; - nutrition de base et portions
; - graphiques essentiels ; - chatbot avec quota limité ; - rappels
essentiels.

**Premium** - programmes adaptatifs avancés ; - coaching IA avec quota
supérieur ; - analyses avancées et rapports ; - vision et analyses
supplémentaires lorsque validées ; - contenus premium ; - suivi
compétition et services professionnels selon offre.

Les rendez-vous avec un professionnel peuvent avoir une tarification
distincte. Ne pas promettre qu'un abonnement donne accès à un médecin
sans contrat et disponibilité réelle.

## 13.3 Architecture paiement

-   abonnement numérique mobile : respecter les règles Google Play /
    Apple App Store applicables ;
-   utiliser le SDK officiel ou un intermédiaire tel que RevenueCat
    après vérification des conditions ;
-   backend valide les reçus / événements et gère les entitlements ;
-   webhooks signés, idempotents et rejouables ;
-   états : pending, active, grace_period, cancelled, expired, refunded,
    billing_issue ;
-   ne jamais stocker les numéros de carte ;
-   sandbox avant production ;
-   passerelles locales/web uniquement après vérification de
    l'éligibilité marchande, du pays, des règles et du type de vente.

------------------------------------------------------------------------

# 14. Sécurité, vie privée et gouvernance

-   HTTPS partout.
-   Authentification serveur, tokens courts et refresh rotation.
-   RBAC + ownership + consentement.
-   Protection contre IDOR/BOLA : un athlète ne peut pas lire l'ID d'un
    autre utilisateur.
-   Chiffrement au repos et sauvegardes testées.
-   Flutter Secure Storage pour les tokens.
-   aucune clé IA ou MongoDB dans l'application.
-   minimisation et rétention des données de santé.
-   consentement séparé caméra, photo repas, Health Connect/HealthKit et
    partage professionnel.
-   export, correction, suppression et révocation des consentements.
-   logs sans données de santé, prompts privés, tokens ou images.
-   journal d'audit des accès professionnels.
-   tests d'autorisation par rôle et par propriétaire.
-   examiner les obligations tunisiennes et celles des autres marchés
    réellement ciblés avec un spécialiste compétent ; ne pas revendiquer
    une conformité juridique sans audit.

------------------------------------------------------------------------

# 15. Sources réelles à étudier et registre des licences

Les liens ci-dessous sont des points de départ. L'agent doit les ouvrir,
noter la date d'accès, lire les conditions, vérifier la version et ne
télécharger que les données autorisées.

## Exercices, vidéos et CV

1.  Qualcomm Exercise Video Dataset (QEVD)\
    https://www.qualcomm.com/developer/software/qevd-dataset\
    Usage potentiel : recherche sur vidéos d'exercices et feedback.
    **Lire le Product License Agreement** et confirmer les usages
    commerciaux, redistribution et restrictions avant tout usage
    produit.

2.  Mendeley --- Multi-View Raw Video Dataset of Seven Fitness Exercises
    with Good/Bad Form Labels\
    https://data.mendeley.com/datasets/kgbb3yn47p\
    Dataset multi-vues, sept exercices, labels qualité et identifiant de
    sujet. La fiche consultée annonce CC BY 4.0 ; vérifier la version
    exacte, les notices, les droits sur les personnes filmées et
    l'attribution. Utiliser prioritairement pour recherche/évaluation,
    pas supposer qu'il suffit à valider un coach universel.

3.  Google AI Edge --- MediaPipe Pose Landmarker\
    https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker\
    Étudier les APIs, les modèles, les plateformes et la licence des
    assets. Benchmarker l'intégration Flutter et Android réel.

4.  Flutter `video_player`\
    https://pub.dev/packages/video_player\
    https://docs.flutter.dev/cookbook/plugins/play-video\
    Vérifier compatibilité SDK et plateformes avant mise à jour.

5.  Mendeley/NLM catalogue de dataset\
    https://datasetcatalog.nlm.nih.gov/dataset?q=0003239263

## Nutrition

6.  ANSES-CIQUAL 2025\
    https://ciqual.anses.fr/cms/en/2025-anses-ciqual-table\
    https://ciqual.anses.fr/cms/en/legal-information\
    Les conditions Open Licence s'appliquent, avec attribution
    explicite. L'intégration de contenu dans une application ou un
    service payant doit être vérifiée au regard des conditions
    spécifiques indiquées par l'ANSES.

7.  USDA FoodData Central\
    https://fdc.nal.usda.gov/\
    API : https://fdc.nal.usda.gov/api-guide/\
    Les données sont annoncées CC0 / domaine public ; conserver la
    citation recommandée et gérer la clé API côté serveur.

8.  Open Food Facts\
    https://openfoodfacts.github.io/openfoodfacts-server/api/\
    API v3 recommandée dans la documentation consultée. Vérifier ODbL,
    Database Contents License, licences des images, attribution, partage
    à l'identique, User-Agent et limites de débit. Les données sont
    contributives et peuvent être incomplètes.

9.  OMS --- activité physique\
    https://www.who.int/europe/news-room/fact-sheets/item/physical-activity\
    https://www.who.int/europe/publications/i/item/9789240014886\
    Utiliser les recommandations générales comme référence éducative,
    pas comme prescription personnalisée.

## Backend, données de santé, paiement et automatisation

10. MongoDB --- FastAPI + PyMongo\
    https://www.mongodb.com/docs/languages/python/pymongo-driver/current/integrations/fastapi-integration/\
    Suivre le driver asynchrone PyMongo recommandé dans la documentation
    actuelle.

11. Health Connect Android\
    https://developer.android.com/health-and-fitness/health-connect\
    Vérifier les types de données, autorisations et politiques de Google
    Play.

12. Apple HealthKit\
    https://developer.apple.com/documentation/healthkit\
    Autorisation explicite et contrôle utilisateur des données.

13. RevenueCat Flutter\
    https://www.revenuecat.com/docs/getting-started/installation/flutter\
    Entitlements :
    https://www.revenuecat.com/docs/getting-started/entitlements\
    Étudier comme option d'abonnement cross-platform, sans supposer que
    cela remplace la validation serveur et les règles des stores.

14. n8n Schedule Trigger\
    https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.scheduletrigger/\
    Webhook :
    https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook\
    Utiliser pour orchestration, pas comme source de vérité métier.

## Registre obligatoire

Créer `docs/data/DATA_SOURCE_REGISTER.md` avec : - source et URL ; -
date d'accès ; - version / DOI / release ; - licence et lien vers la
licence ; - usage autorisé ; - usage commercial autorisé ou non confirmé
; - redistribution autorisée ou non confirmée ; - attribution
obligatoire ; - transformations effectuées ; - checksum ; - responsable
de validation ; - décision : accepted / research-only / rejected /
pending-legal-review.

Créer un `DATASET_CARD.md` par jeu de données et une fiche de modèle ML
pour chaque modèle entraîné.

------------------------------------------------------------------------

# 16. Plan de réalisation obligatoire, phase par phase

## Phase 0 --- Audit intégral sans aucune modification

Livrables : - `AUDIT_CURRENT_STATE.md` - `FEATURE_STATUS_MATRIX.md` -
`DATA_INVENTORY.md` - `SECURITY_AUDIT.md` -
`MIGRATION_GAP_ANALYSIS.md` - `DATA_SOURCE_REGISTER.md` (sources à
vérifier, sans intégration)

Tâches : 1. Lire tous les `.md` fournis, README, notes, rapports et
prompts. 2. Lire le code Flutter, tests, routes, providers, services,
modèles, assets, SQL/SQLite, Supabase, configuration et scripts. 3.
Identifier le backend réellement présent ; vérifier s'il existe un
dossier FastAPI, ses dépendances, routes et tests. 4. Vérifier la
présence et l'état de MongoDB Atlas dans les variables de configuration
sans afficher les secrets. 5. Établir la matrice complète des
fonctionnalités : fonctionnelle, partielle, démo, cassée, absente,
orpheline. 6. Vérifier tous les rôles, permissions et parcours. 7.
Exécuter `flutter analyze`, `flutter test`, build debug et tests backend
si présents. 8. Vérifier les secrets, permissions caméra, stockage,
dépendances, licences et appels externes. 9. Cartographier les données
persistées, temporaires, codées en dur, historiques et manquantes. 10.
Vérifier les données déjà présentes : `ciqual_2025.xlsx`,
`free_exercise_db.json`, `wger_*`, catalogues traités, médias et
modèles. 11. Rechercher les liens de source dans les documents et
vérifier leur validité. 12. Établir la stratégie de migration
SQLite/Supabase vers FastAPI/MongoDB sans perte. 13. Prioriser P0
sécurité/perte de données, P1 blocages fonctionnels, P2
architecture/performance, P3 amélioration.

**Interdiction :** ne modifier aucun code, dépendance, base, asset,
configuration ou fichier de documentation durant cette phase. Ne pas
lancer de migration. Remettre les rapports et s'arrêter.

## Phase 1 --- Recherche et validation des données réelles

Après approbation de la Phase 0 : - télécharger les datasets uniquement
après validation de licence ; - auditer les données déjà présentes avant
de télécharger des doublons ; - nettoyer, normaliser, dédupliquer ; -
documenter provenance et attribution ; - intégrer CIQUAL/USDA/OFF selon
licences ; - construire un catalogue exercice stable ; - vérifier les
médias un par un ; - créer dataset cards et tests qualité ; - ne pas
encore entraîner un modèle si la qualité/quantité est insuffisante.

## Phase 2 --- Backend FastAPI + MongoDB et migration contrôlée

-   établir une API `/api/v1` ;
-   définir les modèles Pydantic et collections ;
-   auth, rôles, ownership et consentements ;
-   indexes et validation ;
-   sauvegarde avant migration ;
-   export SQLite/Supabase ;
-   mapping et migration par lots ;
-   rapports de comptage, checksums et vérification des échantillons ;
-   tests de non-régression ;
-   garder SQLite en cache/offline ;
-   ne retirer l'ancien système qu'après validation et rollback testé.

## Phase 3 --- Profil intelligent et moteur de programme

-   onboarding ;
-   mesures et historiques ;
-   objectifs et niveau ;
-   génération de programmes par règles déterministes ;
-   explication des recommandations ;
-   validation humaine ;
-   planification et versionning.

## Phase 4 --- Nutrition et plans alimentaires

-   source nutritionnelle fiable ;
-   portions ;
-   recettes locales ;
-   journal de repas ;
-   plan quotidien/hebdomadaire ;
-   nutritionniste et assignation ;
-   analyse photo seulement après pipeline de validation.

## Phase 5 --- Vidéos et anatomie 3D

-   lecteur vidéo complet ;
-   provenance des médias ;
-   modèle anatomique GLB interactif ;
-   mapping muscles/exercices ;
-   tests Android réel ;
-   fallback accessible.

## Phase 6 --- Computer Vision MVP

-   prototype squat et curl ;
-   MediaPipe / alternative benchmarkée ;
-   calibration caméra ;
-   comptage et feedback explicable ;
-   consentement, local-first ;
-   tests multi-personnes et appareils ;
-   pas de déploiement général avant métriques minimales.

## Phase 7 --- AI Coach / RAG

-   corpus validé ;
-   personnalisation consentie ;
-   réponses structurées ;
-   sécurité et quotas ;
-   historique conversationnel ;
-   tests de référence et citations.

## Phase 8 --- ML de progression et prédiction

-   qualité et volume de données longitudinales ;
-   baseline statistique ;
-   évaluation temporelle ;
-   intervalles d'incertitude ;
-   monitoring et versioning ;
-   déploiement progressif uniquement si utile et fiable.

## Phase 9 --- Planning, absences, notifications et n8n

-   états de séance ;
-   logique absence/replanification ;
-   SSE + push + SMTP ;
-   notifications par rôle et consentement ;
-   n8n optionnel, webhook signé et idempotent.

## Phase 10 --- Analytics Power BI

-   KPI par rôle et fonctionnalité ;
-   historique réel ;
-   charts choisis selon données ;
-   filtres connectés ;
-   drill-down et exports ;
-   aucune donnée fictive.

## Phase 11 --- Compétition et professionnels

-   calendrier compétition ;
-   alertes et messages de soutien ;
-   coachs, nutritionnistes et médecins vérifiés ;
-   rendez-vous et partage contrôlé.

## Phase 12 --- Freemium, Premium et paiements

-   définir l'offre et les quotas ;
-   écrans de transparence et consentement ;
-   sandbox ;
-   validation backend des achats ;
-   webhooks idempotents ;
-   tests annulation, renouvellement, remboursement et restauration ;
-   activation production après validation juridique/commerciale.

## Phase 13 --- Stabilisation et release

-   tests unitaires, widgets, intégration, API, sécurité, migration et
    charge ;
-   Android réel, iOS si ciblé ;
-   accessibilité, performances, mode hors ligne ;
-   observabilité et sauvegarde ;
-   rapport de release et limites connues.

Aucune phase ne commence sans validation de la précédente.

------------------------------------------------------------------------

# 17. Critères d'acceptation transverses

Une fonctionnalité n'est « terminée » que si : - le parcours fonctionne
réellement ; - les permissions sont testées ; - les données proviennent
de la bonne source ; - les états loading/empty/error/offline sont
présents ; - les tests automatisés pertinents passent ; - les logs ne
contiennent pas de secrets ou données sensibles ; - les métriques et
graphiques sont reproductibles ; - les liens et médias sont autorisés
; - les limites sont expliquées à l'utilisateur ; - la documentation et
la matrice de fonctionnalités sont mises à jour.

Le rapport de phase doit préciser les fichiers modifiés, les commandes
exactes et sorties, les tests, les captures utiles, les risques et ce
qui reste à faire.

------------------------------------------------------------------------

# 18. Priorité de réalisation recommandée

1.  Audit, secrets, permissions, données et sauvegardes.
2.  Décision d'architecture et migration FastAPI/MongoDB sans perte.
3.  Fiabilisation des parcours existants.
4.  Profil, mesures, objectifs et programme de base.
5.  Catalogue d'exercices, nutrition sourcée et historiques.
6.  Planning et notifications.
7.  Vidéos et anatomie 3D.
8.  Computer Vision limitée à deux exercices.
9.  Chatbot RAG personnalisé.
10. ML longitudinal après accumulation de données.
11. Analytics globaux.
12. Professionnels, compétitions et paiement Premium.

Cette priorité évite de construire des fonctions IA avancées sur des
données non fiables ou une architecture non sécurisée.
