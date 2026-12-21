# Gestion du contenu des fonctionnalités

L’application lit le contenu publié depuis `public.feature_content` avec la
fonction RPC `get_feature_content`. Les pages n’ont pas de contenu de
démonstration de remplacement : si Supabase n’est pas configuré, elles
affichent un état d’indisponibilité ou une liste vide.

## Préparer le projet

1. Appliquer les migrations du dossier `supabase/migrations` au projet voulu
   avec la Supabase CLI (`supabase link`, puis `supabase db push`) ou avec
   l’éditeur SQL du tableau de bord.
2. Vérifier que le bucket public `feature-media` existe.
3. Charger les médias autorisés dans ce bucket via le tableau de bord Storage.
   Utiliser les URL HTTPS publiques retournées par Storage; ne pas ajouter de
   clé `service_role` à Flutter.
4. Générer les lignes de contenu initiales avec le script de peuplement
   `scripts/prepare_datasets/generate_feature_content_seed.py`, puis appliquer
   le SQL produit (`supabase/seed/feature_content_seed.sql`) avec l’éditeur SQL.
   Les campagnes exigent des médias HTTPS sous licence vérifiée : elles restent
   à créer manuellement avec le tableau de bord.
5. Publier une ligne en définissant `is_published = true` et, au besoin,
   `published_at`, `expires_at`, `locale` et `target_role`. Une valeur
   `target_role` de `all` rend le contenu visible à tous les rôles; les autres
   valeurs acceptées (`athlete`, `coach`, `administrator`, `superuser`,
   `admin`, `club manager`) sont comparées sans tenir compte de la casse.

Les contenus doivent être vérifiés avant publication. Fournir l’attribution et
les informations de licence pour chaque image ou vidéo, et ne publier que les
médias dont l’utilisation est autorisée.

## Fonctionnalités et champs attendus

| `feature` | `payload` minimum |
| --- | --- |
| `home_categories` | `name`, `icon` |
| `campaigns` | `tag`, `title`, `description`, `campaignType`, `languages`, `imageUrl`, `altText`, `license`, `licenseUrl`, `attribution`; `videoUrl`, `videoLicense`, `videoLicenseUrl` et `videoAttribution` sont requis ensemble lorsque la vidéo est définie; `ctaRoute` et `ctaLabel` sont facultatifs |
| `exercise_catalog` | `name`, `category`; les instructions, groupes musculaires, équipement, difficulté et médias sont facultatifs |
| `muscle_groups` | `name`, `zone`; `secondary` est une liste facultative |
| `tunisian_dishes` | `name` uniquement pour proposer un nom; ce contenu ne représente pas une recette ni un profil nutritionnel vérifié |
| `nutrition_tips`, `meal_plans`, `ramadan_guidance`, `challenges`, `subscription_plans` | `title` et au moins un de `description` ou `body`; `details` est une liste facultative |

Les noms de routes de campagne sont contrôlés par une liste autorisée dans
l’application. Les valeurs non reconnues ne créent pas de navigation.

## Médias des pages de contenu

Dans les fonctionnalités affichées par `FeatureContentListPage`, `image` et
`video` sont des objets facultatifs. Les URLs doivent être HTTPS. Exemple de
forme (remplacer les valeurs par des médias et attributions vérifiés) :

```json
{
  "title": "Titre publié",
  "description": "Résumé vérifié",
  "body": "Texte éditorial validé.",
  "details": ["Détail validé"],
  "image": {
    "url": "https://<project>.supabase.co/storage/v1/object/public/feature-media/<image>",
    "license": "<licence>",
    "licenseUrl": "https://<url-de-la-licence>",
    "attribution": "<auteur ou source>",
    "altText": "<description accessible de l’image>"
  },
  "video": {
    "url": "https://<project>.supabase.co/storage/v1/object/public/feature-media/<video>",
    "license": "<licence>",
    "licenseUrl": "https://<url-de-la-licence>",
    "attribution": "<auteur ou source>",
    "altText": ""
  }
}
```

Le carrousel `campaigns` utilise des champs distincts au niveau supérieur du
`payload` (`imageUrl`, `license`, `licenseUrl`, etc.). Pour `exercise_catalog`,
les médias `image` et `video` sont des objets avec `url`, `license`,
`licenseUrl` et `sourceUrl`; une vidéo peut aussi fournir `durationSeconds`.
Les clés issues du pipeline d’export des jeux de données (`metadata_source`,
`license_url`, `source_url`, `duration_seconds`, `primary_muscles`,
`secondary_muscles`) sont aussi acceptées par l’analyseur Dart.

## Mise à jour et vérification

Les enregistrements publiés sont ordonnés par `sort_order`. Pour retirer un
contenu sans supprimer son historique, remettre `is_published` à `false` ou
renseigner une date d’expiration. Après publication, ouvrir les fonctionnalités
dans l’application avec la configuration Supabase du projet et vérifier les
URLs média sur un appareil cible. Aucune campagne, recette, offre tarifaire ou
vidéo n’est préchargée automatiquement par cette migration.
