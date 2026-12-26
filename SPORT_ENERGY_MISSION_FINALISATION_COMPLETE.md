# SPORT ENERGY — MISSION DE FINALISATION COMPLÈTE
## Vidéothèque locale, identité visuelle, catalogue premium, contenus média, IA / ML / Computer Vision

> **Dossier média fourni par l'utilisateur :** `fitness_gym_works`  
> **Branche Git cible :** `version_cloud`  
> **Architecture cible :** Flutter + FastAPI/Python + MongoDB + stockage média compatible Backblaze B2 + cache local SQLite  
> **Référence éditoriale :** catalogue ZIVA Velocity 2026  
> **Objectif :** finaliser réellement le produit SPORT ENERGY, pas seulement produire une maquette ou une liste de tâches.

---

# 0. MISSION ET RÉSULTAT ATTENDU

Tu es un architecte logiciel senior, ingénieur Flutter/Dart, Python/FastAPI, MongoDB, Media Engineering, Computer Vision, Machine Learning, IA générative, UX/UI et QA.

Tu dois auditer le dépôt complet, examiner les médias locaux fournis, compléter les fonctionnalités déjà commencées, remplacer correctement les anciennes vidéos par les nouvelles vidéos de démonstration, créer une identité visuelle professionnelle, enrichir les images de l'accueil et des exercices, et finaliser le catalogue SPORT ENERGY.

Le résultat final doit être une application cohérente et utilisable avec :
- des vidéos d'exercices réellement visibles et lisibles dans l'application avec les description details de chaque exercice;
- des images professionnelles pour l'accueil, les bannières, les catégories, les exercices et les publications ;
- un catalogue complet d'équipements et d'exercices, consultable dans l'application et exportable en PDF ;
- des modules IA, ML et Computer Vision fonctionnels, reliés à de vraies données ;
- des parcours cohérents pour les rôles et fonctionnalités déjà présents ;
- des tests exécutés et un rapport honnête sur ce qui fonctionne réellement.

**Ne te limite pas à créer des écrans statiques, des boutons décoratifs, des données fictives ou des fonctions qui retournent toujours une réponse simulée.** Toute fonctionnalité annoncée comme terminée doit être reliée à son service, ses données, ses permissions, ses états de chargement/erreur et ses tests.

Le contenu visible aux utilisateurs doit rester sportif, éditorial et professionnel. Ne pas afficher de texte de développement tel que « Intégration dans Flutter », « Backend », « API », « architecture technique » ou « Computer Vision pipeline » dans les pages du catalogue destinées aux sportifs.

---

# 1. RÈGLES ABSOLUES DE TRAVAIL ET GIT

1. Commencer par vérifier le dépôt, la branche active, le statut Git et les derniers commits.
2. Travailler exclusivement sur `version_cloud`.
3. Si la branche n'existe pas localement, vérifier les branches distantes avant toute création.
4. Ne jamais travailler sur `main`.
5. Ne jamais fusionner dans `main` sans autorisation explicite.
6. Préserver les modifications existantes et non commitées. Ne jamais faire de `reset --hard`, `clean -fd`, suppression massive ou écrasement non justifié.
7. Ne jamais supprimer les anciens médias avant d'avoir vérifié que les nouveaux fonctionnent et que toutes les références ont été migrées.
8. Ne jamais committer `.env`, clés API, secrets, tokens, mots de passe, credentials B2 ou identifiants privés.
9. Utiliser la version locale MongoDB/FastAPI prévue par le projet. **Ne pas réintroduire Supabase** et ne pas migrer vers une autre architecture.
10. Respecter l'architecture actuelle : Flutter, FastAPI/Python, MongoDB, SQLite pour le cache/offline si déjà prévu, stockage objet compatible Backblaze B2.
11. Effectuer des commits petits, descriptifs et cohérents, puis pousser sur `origin/version_cloud`.
12. Ne pas rendre les tests sur téléphone physique obligatoires pour déclarer le développement terminé. Exécuter les tests automatisés disponibles et documenter séparément les vérifications manuelles éventuellement utiles.

Avant toute modification, produire un audit court :
- structure du dépôt ;
- branche et statut Git ;
- applications et rôles existants ;
- architecture Flutter/FastAPI/MongoDB ;
- système actuel de vidéos et d'images ;
- catalogue déjà présent ;
- fonctionnalités IA/ML/CV déjà développées ;
- fonctionnalités manquantes ou cassées ;
- dépendances et tests disponibles.

---

# 2. AUDIT OBLIGATOIRE DU DOSSIER `fitness_gym_works`

Le dossier `fitness_gym_works` est déjà placé dans l'environnement du projet par l'utilisateur.

## 2.1 Localiser et inventorier

- Rechercher le dossier `fitness_gym_works` dans le dépôt et dans les emplacements de travail accessibles.
- Ne pas supposer son chemin exact : le trouver réellement.
- Parcourir récursivement tous ses sous-dossiers.
- Identifier les vidéos, images, GIF, illustrations, PDF, fichiers audio et archives.
- Ne modifier ni déplacer ni supprimer les originaux.
- Produire un inventaire `docs/media/fitness_gym_works_inventory.md` avec :
  - chemin relatif ;
  - nom ;
  - extension ;
  - taille ;
  - dimensions/résolution si applicables ;
  - durée, codec et résolution pour les vidéos si détectables ;
  - catégorie proposée ;
  - état de lecture/décodage ;
  - doublons probables ;
  - destination recommandée dans l'application.

Utiliser des outils locaux tels que `ffprobe`, `ffmpeg`, scripts Python ou bibliothèques déjà installées. Ne pas installer des dépendances lourdes sans nécessité.

## 2.2 Classer les vidéos

Créer une classification cohérente, par exemple :
- `exercise_demos/chest/`
- `exercise_demos/back/`
- `exercise_demos/shoulders/`
- `exercise_demos/biceps/`
- `exercise_demos/triceps/`
- `exercise_demos/quadriceps/`
- `exercise_demos/hamstrings/`
- `exercise_demos/glutes/`
- `exercise_demos/calves/`
- `exercise_demos/abs_core/`
- `exercise_demos/cardio/`
- `exercise_demos/functional/`
- `exercise_demos/mobility/`
- `equipment_demos/`
- `programs/`
- `posters/`
- `banners/`
- `thumbnails/`

La classification doit être basée sur le contenu réel de chaque média, pas uniquement sur son nom. En cas de doute, marquer le média « à vérifier » au lieu d'inventer son contenu.

## 2.3 Contrôler la qualité des vidéos

Pour chaque vidéo :
- vérifier qu'elle s'ouvre et se décode ;
- vérifier durée, résolution, orientation et ratio ;
- détecter les fichiers vides ou corrompus ;
- détecter les doublons exacts et quasi-doublons ;
- générer une miniature pertinente ;
- normaliser les noms de fichiers sans écraser les originaux ;
- préparer une version de lecture optimisée si nécessaire ;
- conserver un lien avec le fichier original.

Ne pas dégrader inutilement les vidéos HD. Prévoir une stratégie de transcodage compatible mobile (MP4/H.264/AAC lorsque pertinent), plusieurs résolutions si le poids le justifie, et un chargement progressif si le lecteur existant le permet.

## 2.4 Relier les vidéos aux exercices

Construire un mapping fiable entre :
- vidéo ;
- exercice ;
- groupe musculaire ;
- équipement ;
- niveau ;
- langue ;
- miniature ;
- durée ;
- source et licence.

Un média ne doit pas être associé à un exercice sur la seule base d'un nom ressemblant. Vérifier visuellement le mouvement. Si le contenu n'est pas identifiable, le laisser non affecté et le signaler dans le rapport.

---

# 3. REMPLACEMENT DES ANCIENNES VIDÉOS

L'objectif est que les vidéos du dossier `fitness_gym_works` deviennent les vidéos de démonstration principales de SPORT ENERGY, à la place des anciennes vidéos lorsqu'une nouvelle correspondance valide existe.

Procédure obligatoire :

1. Auditer toutes les sources actuelles de vidéos : assets Flutter, URLs distantes, MongoDB, stockage objet, seeders, services et écrans.
2. Inventorier toutes les références utilisées par les exercices et les programmes.
3. Faire correspondre les nouvelles vidéos aux exercices existants.
4. Mettre à jour les références des exercices pour utiliser les nouveaux médias validés.
5. Mettre à jour les miniatures et métadonnées.
6. Conserver une stratégie de repli lorsqu'une nouvelle vidéo est absente ou invalide.
7. Tester la lecture réelle dans les écrans concernés.
8. Vérifier le cache, le streaming, les erreurs réseau, le chargement et la reprise si ces capacités existent.
9. Ne retirer les anciennes références qu'après validation complète de la migration.
10. Générer un rapport indiquant précisément :
   - vidéos trouvées ;
   - vidéos valides ;
   - vidéos rejetées ;
   - exercices reliés ;
   - anciennes vidéos remplacées ;
   - exercices sans démonstration ;
   - doublons ;
   - éventuels problèmes de licence.

**Ne pas afficher un lecteur vidéo vide ou un bouton Play qui ne fait rien.** En l'absence de vidéo valide, afficher une illustration et un message clair.

---

# 4. RECHERCHE ET AJOUT D'IMAGES PROFESSIONNELLES

Créer une bibliothèque d'images cohérente pour :

## 4.1 Accueil et identité
- hero banner principal ;
- image d'accueil fitness premium ;
- bannières secondaires ;
- images de catégories ;
- visuels de bienvenue ;
- arrière-plans adaptés aux cartes ;
- visuels de promotions et d'annonces.

## 4.2 Exercices
- couverture par groupe musculaire ;
- images de démonstration ;
- miniatures des vidéos ;
- illustrations des positions de départ et d'arrivée ;
- visuels anatomiques ;
- images de matériel associé.

## 4.3 Équipements
- cardio ;
- machines guidées ;
- haltères et poids libres ;
- racks et bancs ;
- kettlebells ;
- accessoires fonctionnels ;
- mobilité et récupération.

## 4.4 Publications et affiches
- affiches de motivation ;
- annonces de défis ;
- événements et compétitions ;
- conseils d'entraînement ;
- nouveautés du catalogue ;
- annonces de programmes ;
- publications communautaires ;
- bannières pour notifications et campagnes.

## 4.5 Recherche sur Google et autres sources

Utiliser la recherche d'images comme moyen de découvrir des ressources, mais **Google Images n'est pas une licence**.

Pour chaque image destinée à l'application commerciale :
- vérifier la source originale ;
- vérifier la licence commerciale ou obtenir une autorisation ;
- vérifier les conditions de modification et de redistribution ;
- enregistrer auteur, source, licence, attribution et date de vérification ;
- éviter les filigranes, images volées, captures de catalogues et contenus non autorisés ;
- ne pas utiliser une image de célébrité ou d'athlète professionnel comme publicité ou endorsement sans les droits nécessaires.

Privilégier les ressources explicitement autorisées pour usage commercial, les banques d'images sous licence adaptée, les médias produits spécialement pour SPORT ENERGY et les illustrations originales.

Le catalogue ZIVA Velocity 2026 peut servir d'inspiration pour :
- cadrage photographique ;
- hiérarchie visuelle ;
- composition des pages ;
- présentation des équipements ;
- présentation des caractéristiques ;
- ambiance premium ;
- structure des familles de produits.

Référence :
https://eurotec.co.il/ziva/assets/brand-20261104/ziva-velocity-2026.pdf

**Ne jamais télécharger puis réutiliser directement les photos, logos, textes ou illustrations protégés de ZIVA.** Créer des visuels originaux ou utiliser des images avec droits commerciaux vérifiés.

Si une image ne possède pas de licence vérifiable, ne pas l'intégrer à la version commerciale. La conserver éventuellement dans un dossier de références non distribué, clairement marqué « non utilisable en production ».

## 4.6 Formats et optimisation

Prévoir :
- WebP/AVIF lorsque compatible ;
- JPEG optimisé pour les photos ;
- PNG uniquement lorsque la transparence est nécessaire ;
- plusieurs tailles adaptées aux usages ;
- miniatures légères ;
- compression sans perte visuelle excessive ;
- noms de fichiers descriptifs et stables.

Ne pas télécharger des centaines d'images non pertinentes. Choisir des visuels utiles, cohérents, de haute qualité et correctement licenciés.

## 4.7 Registre des droits

Créer `docs/media/media_licenses.csv` ou JSON avec :
- asset_id ;
- fichier ;
- type ;
- source_url ;
- auteur ;
- licence ;
- usage commercial autorisé ;
- attribution obligatoire ;
- restrictions ;
- date de vérification ;
- statut (`approved`, `pending`, `rejected`).

Créer `docs/media/IMAGE_SOURCES_AND_LICENSES.md`.

---

# 5. IDENTITÉ VISUELLE ET EXPÉRIENCE D'ACCUEIL

Créer une identité SPORT ENERGY premium, originale et cohérente.

Nom : SPORT ENERGY  
Collection : PERFORMANCE GUIDE  
Slogan : TRAIN SMARTER. GET STRONGER.

Palette :
- charbon `#111820` ;
- gris acier `#26323B` ;
- blanc cassé `#F3F5F6` ;
- vert électrique `#D9FF3F`.

Préparer :
- logo principal ;
- logo compact ;
- icône d'application ;
- variante claire et sombre ;
- bannière d'accueil ;
- affiches promotionnelles ;
- couvertures des catégories ;
- miniatures uniformes ;
- système de typographie et d'espacement.

Améliorer l'accueil avec de vrais visuels professionnels, mais préserver les parcours fonctionnels existants. Ne pas remplacer une interface fonctionnelle par une image statique.

L'accueil doit mettre en avant les fonctionnalités réelles : entraînement, exercices, vidéos, programmes, progression, nutrition et catalogue.

---

# 6. CATALOGUE COMPLET SPORT ENERGY

Créer un véritable guide de référence, inspiré de la qualité éditoriale des catalogues professionnels.

Le catalogue doit être visible dans l'application et exportable en PDF. Les deux formats doivent utiliser les mêmes données validées.

## 6.1 Familles d'équipements

Inclure au minimum :

### Cardio
Tapis de course, tapis incurvé, vélo stationnaire, vélo indoor, vélo elliptique, rameur, SkiErg, stepper, stair climber, air bike, assault bike.

### Machines de musculation
Chest press, incline chest press, pec deck, butterfly, lat pulldown, seated row, low row, high row, assisted pull-up, shoulder press, lateral raise machine, reverse pec deck, leg press, hack squat, leg extension, leg curl assis/couché/debout, calf raise, hip thrust machine, glute kickback, hip abductor/adductor, biceps curl, triceps extension, abdominal crunch, rotary torso, back extension.

### Poids libres
Haltères, dumbbells réglables, barres olympiques, barres EZ, disques, bumper plates, fractional plates, bancs plats/inclinables/déclinables, power racks, half racks, squat racks, Smith machines, plateformes et rangements.

### Functional Training
Kettlebells, wall balls, medicine balls, slam balls, battle ropes, power sandbags, Bulgarian bags, sleds, plyometric boxes, suspension trainers, anneaux, bandes élastiques, cordes à sauter, échelles d'agilité, cônes, parallettes, landmine attachments.

### Rigs et stations
Functional rigs, pull-up stations, stations multifonctions, rangements et accessoires de fixation.

### Mobilité et récupération
Tapis, foam rollers, massage balls, stretching straps, mobility bands, balance boards et balance pads.

## 6.2 Encyclopédie d'exercices

Objectif initial : au moins 200 exercices réellement documentés, avec extension progressive vers 300–500 si les données et médias vérifiés le permettent.

Inclure toutes les familles :
- pectoraux ;
- dos ;
- épaules ;
- biceps ;
- triceps ;
- avant-bras ;
- quadriceps ;
- ischio-jambiers ;
- fessiers ;
- adducteurs ;
- mollets ;
- abdominaux ;
- gainage ;
- corps entier ;
- cardio ;
- functional fitness ;
- poids du corps ;
- mobilité.

Pour chaque exercice :
- nom français et anglais ;
- description ;
- groupe musculaire principal et secondaire ;
- équipement ;
- niveau ;
- position de départ ;
- exécution par étapes ;
- respiration ;
- erreurs fréquentes ;
- variantes ;
- précautions ;
- séries/répétitions indicatives ;
- vidéo de démonstration si disponible ;
- illustration ou miniature ;
- source et droits du média.

Ne pas inventer des vidéos, images, références de produits ou caractéristiques techniques.

## 6.3 Fiches d'équipement professionnelles

Chaque fiche :
- grande image ;
- nom ;
- catégorie ;
- description originale ;
- fonction ;
- caractéristiques confirmées ;
- dimensions/poids seulement si disponibles et vérifiés ;
- matériaux uniquement si confirmés ;
- réglages ;
- accessoires compatibles ;
- exercices possibles ;
- muscles sollicités ;
- conseils de sécurité et entretien.

Distinguer les équipements génériques des produits de marque. Les références fabricants doivent être vérifiées.

## 6.4 Atlas musculaire

Créer un atlas visuel des groupes musculaires, avec :
- illustrations anatomiques autorisées ;
- localisation ;
- fonction générale ;
- exercices ;
- équipements compatibles.

## 6.5 Programmes et guides
- Full Body ;
- Upper/Lower ;
- Push/Pull/Legs ;
- débutant/intermédiaire/avancé ;
- force ;
- hypertrophie ;
- endurance ;
- conditionnement ;
- mobilité ;
- fitness racing.

Créer des séances adaptables au niveau, aux objectifs, au matériel disponible et à la fréquence choisie.

## 6.6 Présentation du PDF

Le PDF doit contenir :
- couverture ;
- sommaire ;
- présentation de la marque ;
- grandes pages de catégories ;
- fiches équipements ;
- fiches exercices ;
- atlas musculaire ;
- programmes ;
- conseils de sécurité ;
- index alphabétique ;
- crédits et licences.

Aucune section du PDF destiné au public ne doit être intitulée « Intégration dans Flutter » ou contenir des détails techniques de développement.

---

# 7. FONCTIONNALITÉS INTELLIGENTES À FINALISER : IA, ML ET CV

Auditer l'existant avant de coder. Réutiliser et compléter les modules déjà présents au lieu de recréer des fonctionnalités en double.

## 7.1 Smart Athlete Profile

Profil sportif basé sur des informations fournies ou confirmées par l'utilisateur :
- taille ;
- poids ;
- âge ;
- genre si nécessaire au calcul demandé ;
- niveau ;
- objectifs ;
- fréquence d'entraînement ;
- préférences ;
- matériel disponible ;
- restrictions et préférences alimentaires facultatives.

Permettre à l'utilisateur de corriger ses informations. Ne jamais déduire une donnée corporelle personnelle sans mesure ou confirmation.

## 7.2 AI Adaptive Coach

Créer un coach qui utilise le profil, les objectifs, l'historique et les performances réelles pour :
- proposer des programmes ;
- recommander des exercices ;
- adapter le niveau ;
- suggérer une progression ;
- expliquer les mouvements ;
- proposer des alternatives selon le matériel ;
- tenir compte des séances effectuées et des séances manquées.

Les recommandations doivent être explicables, traçables et prudentes. Ne pas présenter une suggestion IA comme un diagnostic médical.

## 7.3 Smart Nutrition

Créer des recommandations nutritionnelles générales personnalisées à partir des informations disponibles :
- objectifs ;
- poids et taille déclarés ;
- activité ;
- préférences alimentaires ;
- contraintes renseignées ;
- historique.

Inclure :
- estimation des besoins énergétiques avec indication de l'incertitude ;
- répartition indicative des macronutriments ;
- idées de repas ;
- recettes ;
- hydratation ;
- suivi alimentaire ;
- alternatives.

Ne pas présenter le système comme un médecin ou un diététicien diplômé. Prévoir des limites et une orientation vers un professionnel lorsque nécessaire.

## 7.4 Computer Vision — Analyse des mouvements

Auditer et compléter le MVP existant, notamment la détection de squat et curl si déjà disponible.

Utiliser MediaPipe Pose ou la solution déjà intégrée et validée.

Fonctions attendues :
- détection de pose ;
- points articulaires ;
- suivi des mouvements ;
- reconnaissance de l'exercice lorsque possible ;
- comptage de répétitions ;
- détection de phases du mouvement ;
- estimation d'angles articulaires ;
- retour technique simple ;
- score de qualité explicable ;
- historique des séances analysées.

Étendre progressivement à des mouvements pertinents :
- squat ;
- push-up ;
- biceps curl ;
- lunge ;
- shoulder press ;
- jumping jack ;
- plank ;
- deadlift uniquement si la méthode est suffisamment fiable et validée.

Contraintes :
- afficher les limites de détection ;
- gérer occlusion, mauvais éclairage et caméra mal positionnée ;
- ne pas affirmer qu'un mouvement est correct si la confiance est insuffisante ;
- demander un cadrage adapté ;
- respecter la confidentialité vidéo ;
- ne pas stocker les vidéos brutes sans nécessité et consentement ;
- tester avec des exemples représentatifs.

Le poids ne peut pas être mesuré de manière fiable par une simple caméra. Le poids doit être saisi ou confirmé par une balance connectée. La taille peut nécessiter un protocole de calibration et ne doit pas être annoncée comme mesure exacte sans validation.

## 7.5 Anatomie 3D

Créer ou compléter une visualisation anatomique interactive :
- vues avant/arrière ;
- sélection d'un muscle ;
- nom français/anglais ;
- description ;
- fonction ;
- exercices correspondants ;
- muscles secondaires.

Utiliser des modèles 3D avec licence compatible. Prévoir une solution de repli 2D si le modèle 3D n'est pas disponible.

## 7.6 Predictive ML — Progression à 6 et 12 mois

Finaliser le module de prédiction de progression :
- évolution du poids déclaré ;
- évolution des mesures corporelles réellement renseignées ;
- évolution des performances ;
- progression des charges et répétitions ;
- régularité ;
- objectifs.

Créer des prévisions à 6 et 12 mois uniquement si l'historique est suffisant. Afficher :
- période couverte ;
- données utilisées ;
- intervalle ou niveau d'incertitude ;
- facteurs influents ;
- avertissement que ce sont des estimations, pas des garanties.

Ne jamais inventer des données d'entraînement pour améliorer artificiellement les résultats du modèle. Si les données sont insuffisantes, afficher « historique insuffisant » et expliquer ce qu'il faut collecter.

Comparer les modèles avec une validation temporelle correcte, éviter les fuites de données et documenter les métriques.

## 7.7 AI Sport Chatbot / RAG

Compléter le chatbot sportif :
- réponses sur les exercices ;
- explication des équipements ;
- programmes ;
- nutrition générale ;
- récupération ;
- consultation du catalogue ;
- réponses fondées sur les contenus validés du projet.

Utiliser un RAG lorsque pertinent, avec sources internes, citations ou références aux fiches concernées. Le chatbot doit reconnaître les questions médicales et ne pas inventer des conseils spécialisés.

## 7.8 Smart Planning

Compléter la planification :
- calendrier d'entraînement ;
- disponibilité ;
- objectifs ;
- fréquence ;
- séances ;
- rappels ;
- détection de conflits ;
- reprogrammation des séances manquées ;
- suivi des présences et absences selon les rôles existants.

## 7.9 Notifications temps réel

Auditer et compléter les notifications existantes :
- SSE si déjà utilisé ;
- push si configuré ;
- SMTP pour les e-mails si configuré ;
- notifications de séance ;
- rappels ;
- changements de planning ;
- absences ;
- objectifs atteints ;
- alertes pertinentes.

Les intégrations externes qui nécessitent des credentials absents doivent être préparées proprement et signalées comme bloquées par configuration, sans simuler un envoi réussi.

## 7.10 Analytics et tableaux de bord

Compléter les tableaux de bord avec de vraies données :
- activité ;
- séances ;
- durée ;
- fréquence ;
- progression ;
- objectifs ;
- exercices favoris ;
- régularité ;
- évolution des performances.

Utiliser les graphiques appropriés : lignes, barres, secteurs, radar, heatmap, scatter et comparaisons temporelles lorsque les données les justifient. Ne jamais afficher de cartes statistiques vides ou de chiffres fictifs.

## 7.11 Athlètes, coachs et professionnels

Auditer les espaces existants pour :
- athlètes ;
- coachs ;
- nutritionnistes ;
- médecins ou professionnels autorisés ;
- administrateurs.

Préserver les rôles et permissions. Ne pas exposer des informations personnelles ou de santé à un rôle non autorisé.

Prévoir les fonctionnalités liées aux athlètes professionnels et compétitions uniquement dans la mesure où elles existent dans le périmètre du produit et peuvent être reliées à des données réelles.

## 7.12 Freemium et paiements

Auditer le modèle freemium/premium existant :
- fonctionnalités gratuites ;
- fonctionnalités premium ;
- abonnements ;
- droits d'accès ;
- statut de paiement ;
- renouvellement ;
- historique.

Ne pas intégrer de fausse passerelle de paiement. Les paiements réels doivent rester désactivés tant que le fournisseur et ses credentials ne sont pas configurés et testés.

## 7.13 Automatisation n8n

Auditer les automatisations existantes ou prévues :
- rappels ;
- notifications ;
- e-mails ;
- tâches planifiées ;
- rapports ;
- workflows d'administration.

Ne pas créer de dépendance bloquante si n8n n'est pas configuré. Documenter les workflows nécessaires et leur statut réel.

---

# 8. ARCHITECTURE ET DONNÉES

Respecter l'architecture existante :
- Flutter pour les interfaces ;
- FastAPI/Python comme gateway et API ;
- MongoDB pour les données ;
- SQLite/cache local si déjà présent ;
- stockage objet compatible Backblaze B2 pour les médias ;
- SSE/SMTP/push selon les intégrations existantes.

Auditer les collections et modèles avant d'en ajouter. Éviter les doublons.

Prévoir des entités cohérentes pour :
- médias ;
- licences ;
- catégories ;
- équipements ;
- exercices ;
- muscles ;
- programmes ;
- séances ;
- vidéos ;
- publications ;
- mesures ;
- objectifs ;
- prédictions ;
- analyses CV ;
- notifications.

Les métadonnées des médias doivent contenir au minimum :
- identifiant stable ;
- type ;
- catégorie ;
- chemin ou clé de stockage ;
- miniature ;
- format ;
- taille ;
- durée si vidéo ;
- résolution ;
- source ;
- licence ;
- état de validation ;
- statut de publication.

Ne pas stocker de gros fichiers vidéo directement dans MongoDB. Stocker les fichiers dans le stockage média adapté et les métadonnées dans MongoDB.

Prévoir des URL de lecture adaptées, cache et contrôle d'accès selon le type de contenu.

---

# 9. QUALITÉ, TESTS ET VALIDATION

Créer ou compléter les tests pour :

## Médias
- inventaire ;
- détection de doublons ;
- intégrité des fichiers ;
- génération des miniatures ;
- mapping vidéo/exercice ;
- lecture vidéo ;
- images manquantes ;
- licences manquantes.

## Catalogue
- catégories ;
- fiches équipements ;
- exercices ;
- filtres ;
- recherche ;
- favoris ;
- export PDF ;
- index et pagination.

## IA / ML / CV
- validation des entrées ;
- cohérence des recommandations ;
- absence de données inventées ;
- tests CV sur cas variés ;
- précision du comptage ;
- confiance et abstention lorsque le résultat est incertain ;
- validation temporelle ML ;
- gestion de l'historique insuffisant ;
- tests chatbot/RAG avec questions de référence.

## Application et backend
- tests unitaires ;
- tests widgets ;
- tests services ;
- tests routes FastAPI ;
- tests MongoDB avec les fixtures adaptées ;
- tests permissions ;
- tests erreurs réseau ;
- tests cache ;
- tests non-régression.

Ne jamais confondre tests avec mocks et validation réelle d'un service externe. Indiquer clairement ce qui a été testé avec une base réelle, une base simulée ou un mock.

---

# 10. LIVRABLES OBLIGATOIRES

Créer ou mettre à jour :

1. `docs/media/fitness_gym_works_inventory.md`
2. `docs/media/IMAGE_SOURCES_AND_LICENSES.md`
3. `docs/media/media_licenses.csv` ou JSON
4. `docs/media/VIDEO_MIGRATION_REPORT.md`
5. `docs/catalog/SPORT_ENERGY_CATALOGUE_CONTENT.md`
6. `docs/AI_ML_CV_STATUS.md`
7. `docs/FINAL_PROJECT_AUDIT.md`
8. Le catalogue PDF professionnel téléchargeable dans le repertoire book_catalogue.
9. Les nouveaux assets organisés et optimisés.
10. Les écrans et services réellement nécessaires.
11. Les tests correspondants.
12. Un rapport final des fonctionnalités terminées, partielles et bloquées.

---

# 11. PLAN D'EXÉCUTION

Travailler par phases, sans s'arrêter après la création d'un plan.

### Phase A — Audit
Auditer le dépôt, les médias locaux, les fonctionnalités existantes et les blocages.

### Phase B — Médias
Inventorier, vérifier, classer et optimiser les vidéos et images de `fitness_gym_works`.

### Phase C — Migration vidéo
Remplacer les anciennes vidéos par les nouvelles vidéos validées, mettre à jour les miniatures et vérifier la lecture dans les parcours existants.

### Phase D — Visuels professionnels
Créer/obtenir des images sous licence commerciale pour accueil, catégories, exercices, publications, affiches et équipements.

### Phase E — Catalogue
Enrichir le catalogue, les fiches d'équipements, les exercices, l'atlas musculaire, les programmes et le PDF.

### Phase F — IA / ML / CV
Auditer et terminer les fonctionnalités intelligentes réellement prévues, en réutilisant l'existant et en documentant les limites.

### Phase G — Intégration et cohérence
Vérifier les parcours complets, les rôles, les données, les médias, le cache et les permissions.

### Phase H — Tests et livraison
Exécuter les tests, corriger les régressions, documenter les limites, commit et push sur `version_cloud`.

Ne pas s'arrêter à une phase simplement parce qu'un rapport a été rédigé. Continuer le travail réalisable. Si une tâche est bloquée par un accès externe ou un secret manquant, terminer les tâches indépendantes et fournir une procédure précise pour lever le blocage.

---

# 12. RAPPORT FINAL EXIGÉ

À la fin, présenter clairement :

1. Branche Git utilisée et dernier commit.
2. Statut du push distant.
3. Nombre de vidéos inventoriées, valides, converties et utilisées.
4. Nombre d'anciennes vidéos remplacées.
5. Nombre d'exercices associés à une vidéo.
6. Nombre d'images ajoutées par catégorie.
7. Statut des licences et ressources en attente.
8. Écrans et parcours finalisés.
9. Statut du catalogue PDF.
10. Fonctionnalités IA terminées.
11. Fonctionnalités ML terminées.
12. Fonctionnalités CV terminées.
13. Résultats des tests avec nombres exacts.
14. Services externes bloqués par credentials ou configuration.
15. Liste des tâches restantes, avec raison et prochaine action.

**Ne jamais annoncer « projet terminé à 100 % » si des fonctionnalités sont simulées, non testées, bloquées ou incomplètes.**

## CONSIGNE FINALE

Commence immédiatement par l'audit complet et l'inspection réelle du dossier `fitness_gym_works`. Ensuite, réalise les phases dans l'ordre et continue jusqu'à finaliser tout ce qui est possible dans l'environnement disponible.

Le résultat doit être une application SPORT ENERGY cohérente, riche en contenus vidéo et visuels professionnels, avec un catalogue premium, des exercices correctement documentés et des fonctionnalités IA/ML/CV réellement opérationnelles.

Préserver le travail existant, ne pas toucher à `main`, ne pas réintroduire Supabase, ne pas exposer de secrets et pousser les changements validés sur `origin/version_cloud`.
