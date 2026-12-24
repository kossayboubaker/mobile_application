const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const { config } = require('./config');
const { connect, getDb, close, ensureIndexes } = require('./db');

const HOME_CATEGORIES = [
  { name: 'Musculation', icon: 'fitness_center' },
  { name: 'Cardio', icon: 'directions_run' },
  { name: 'Mobilité', icon: 'self_improvement' },
  { name: 'Force', icon: 'bolt_rounded' },
  { name: 'Nutrition', icon: 'restaurant' },
  { name: 'Progression', icon: 'insights_rounded' },
  { name: 'Équipe', icon: 'group' },
];

// Campaign posters for the 3D carousel. Images are Wikimedia Commons photos
// (CC BY 2.0) referenced with their attribution and license URL.
const CAMPAIGNS = [
  {
    contentKey: 'campaign_force_posture',
    payload: {
      tag: 'DÉFI 4 SEMAINES',
      title: 'Programme Force & Posture',
      description: '4 séances guidées par semaine avec suivi IA et vidéos HD.',
      campaignType: 'program',
      languages: ['fr'],
      imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/e/e0/Strong_woman_performs_shoulder_press_exercise_in_fitness_gym_during_afternoon_workout_session.jpg/1280px-Strong_woman_performs_shoulder_press_exercise_in_fitness_gym_during_afternoon_workout_session.jpg',
      license: 'CC BY 2.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/2.0',
      attribution: 'Shixart1985 via Wikimedia Commons',
      altText: 'Femme effectuant un développé épaules en salle de sport',
      ctaRoute: '/workouts',
      ctaLabel: 'Voir les programmes',
    },
  },
  {
    contentKey: 'campaign_ia_vision',
    payload: {
      tag: 'IA & VISION',
      title: 'Coach IA + Analyse de Mouvement',
      description: 'Pose 3D, comptage de répétitions et conseils personnalisés.',
      campaignType: 'feature',
      languages: ['fr'],
      imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/e/ee/Fitness_enthusiast_performing_a_lunge_exercise_with_a_weight_plate_in_a_gym_environment.jpg/1280px-Fitness_enthusiast_performing_a_lunge_exercise_with_a_weight_plate_in_a_gym_environment.jpg',
      license: 'CC BY 2.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/2.0',
      attribution: 'Shixart1985 via Wikimedia Commons',
      altText: 'Homme réalisant une fente avec une plaque de poids',
      ctaRoute: '/athlete/ask-me-gym',
      ctaLabel: 'Essayer le coach IA',
    },
  },
  {
    contentKey: 'campaign_assiette_equilibree',
    payload: {
      tag: 'NUTRITION',
      title: 'Assiette Équilibrée',
      description: 'Plats tunisiens et valeurs nutritionnelles vérifiées CIQUAL.',
      campaignType: 'nutrition',
      languages: ['fr'],
      imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/4/48/A_Nice_Healthy_Salad_%2816778139831%29.jpg/1280px-A_Nice_Healthy_Salad_%2816778139831%29.jpg',
      license: 'CC BY 2.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/2.0',
      attribution: 'milo-photo via Wikimedia Commons',
      altText: 'Salade saine colorée dans un bol',
      ctaRoute: '/athlete/calories-calculator',
      ctaLabel: 'Calculer mes calories',
    },
  },
  {
    contentKey: 'campaign_kpi_progression',
    payload: {
      tag: 'PROGRESSION',
      title: 'Suivi KPI Power BI',
      description: 'Poids, IMC, séances et objectifs sur un tableau de bord interactif.',
      campaignType: 'analytics',
      languages: ['fr'],
      imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/9/99/Woman_performing_strength_training_exercise_in_a_gym_during_evening_hours_for_fitness_and_health_improvement.jpg/1280px-Woman_performing_strength_training_exercise_in_a_gym_during_evening_hours_for_fitness_and_health_improvement.jpg',
      license: 'CC BY 2.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/2.0',
      attribution: 'Shixart1985 via Wikimedia Commons',
      altText: 'Femme en entraînement de force en salle de sport',
      ctaRoute: '/progress-charts',
      ctaLabel: 'Voir mes statistiques',
    },
  },
];

function readJson(filePath, fallback = null) {
  try {
    return JSON.parse(fs.readFileSync(filePath, 'utf8'));
  } catch (_) {
    return fallback;
  }
}

function catalogPayload(record, localVideo) {
  const muscles = [
    ...new Set([
      ...(record.muscleGroups || []),
      ...(record.primary_muscles || []),
      ...(record.secondary_muscles || []),
    ]),
  ];
  const asset = (kind) => {
    const media = record[kind];
    if (!media || !media.url) return null;
    const duration = media.durationSeconds ?? media.duration_seconds;
    return {
      url: media.url,
      license: media.license || '',
      licenseUrl: media.licenseUrl || media.license_url || '',
      sourceUrl: media.sourceUrl || media.source_url || '',
      ...(media.author ? { author: media.author } : {}),
      ...(kind === 'video' && typeof duration === 'number' ? { durationSeconds: duration } : {}),
    };
  };
  const payload = {
    name: record.name_fr || record.name || '',
    category: record.category || '',
    difficulty: record.difficulty || '',
    equipment: record.equipment || '',
    muscleGroups: muscles,
    instructions: record.instructions || [],
    metadataSource: record.metadataSource || record.metadata_source || null,
    metadataSourceUrl: record.metadataSourceUrl || record.metadata_source_url || null,
    metadataLicense: record.metadataLicense || record.metadata_license || null,
    metadataLicenseUrl: record.metadataLicenseUrl || record.metadata_license_url || null,
    metadataAuthor: record.metadataAuthor || record.metadata_author || null,
  };
  const image = asset('image');
  const video = asset('video');
  if (image) payload.image = image;
  if (video) payload.video = video;
  if (localVideo) {
    payload.localVideo = localVideo.url;
    payload.videoAttribution = localVideo.attribution;
    payload.videoLicense = localVideo.license;
    payload.videoLicenseUrl = localVideo.licenseUrl;
    payload.videoAuthor = localVideo.author;
    payload.videoSha256 = localVideo.sha256;
  }
  return payload;
}

async function seed() {
  await connect();
  await ensureIndexes();
  const db = getDb();
  const now = new Date();

  const catalog = readJson(path.join(config.dataDir, '..', 'assets', 'data', 'exercise_catalog.json')) || [];
  const nutrition = readJson(path.join(config.dataDir, 'processed', 'nutrition_catalog.json')) || {};
  const videoCatalog = readJson(path.join(config.dataDir, 'processed', 'video_catalog.json')) || {};
  const videoByExercise = new Map();
  for (const item of videoCatalog.items || []) {
    if (!item.local_file || !item.exercise_id) continue;
    const current = videoByExercise.get(item.exercise_id);
    if (!current || (item.is_main && !current.is_main)) videoByExercise.set(item.exercise_id, item);
  }

  // Exercises
  const exerciseOps = catalog.map((record, index) => {
    const local = videoByExercise.get(record.id);
    const doc = {
      ...record,
      id: record.id,
      sort_order: index,
      updatedAt: now,
      ...(local
        ? {
            local_video: {
              path: `/media/videos/${path.basename(local.local_file)}`,
              file: local.local_file,
              sha256: local.sha256,
              author: local.author,
              license: local.license,
              licenseUrl: local.license_url,
              attribution: local.attribution,
              sourceUrl: local.url,
            },
          }
        : {}),
    };
    return { updateOne: { filter: { id: record.id }, update: { $set: doc }, upsert: true } };
  });
  if (exerciseOps.length) await db.collection('exercises').bulkWrite(exerciseOps, { ordered: false });

  // Foods
  const foodOps = [];
  for (const item of nutrition.ciqual_2025 || []) {
    foodOps.push({
      updateOne: {
        filter: { 'food_id': item.id },
        update: {
          $set: {
            id: item.id,
            food_id: item.id,
            type: 'ciqual',
            name: item.name,
            source: item.source || 'anses_ciqual_2025',
            source_code: item.source_code || null,
            group: item.group || '',
            subgroup: item.subgroup || '',
            kcal_100g: item.kcal_100g,
            protein_100g: item.protein_100g,
            carbs_100g: item.carbs_100g,
            fat_100g: item.fat_100g,
            sugars_100g: item.sugars_100g ?? null,
            fibers_100g: item.fibers_100g ?? null,
            nutrition_verified: item.nutrition_verified === true,
            license: item.license || 'etalab-2.0',
            updatedAt: now,
          },
        },
        upsert: true,
      },
    });
  }
  for (const dish of nutrition.curated_dishes || []) {
    foodOps.push({
      updateOne: {
        filter: { food_id: dish.id },
        update: {
          $set: {
            id: dish.id,
            food_id: dish.id,
            type: 'curated_dish',
            name: dish.name,
            description: dish.description || '',
            emoji: dish.emoji || '',
            default_portion_g: dish.default_portion_g ?? 100,
            category: dish.category || '',
            source: dish.source || 'sport_energy_common_curated',
            kcal_100g: dish.kcal_100g,
            protein_100g: dish.protein_100g,
            carbs_100g: dish.carbs_100g,
            fat_100g: dish.fat_100g,
            nutrition_verified: dish.nutrition_verified === true,
            verification_note: dish.verification_note || '',
            updatedAt: now,
          },
        },
        upsert: true,
      },
    });
  }
  if (foodOps.length) await db.collection('foods').bulkWrite(foodOps, { ordered: false });

  // Feature content
  const featureOps = [];
  const featureBase = { locale: 'fr', target_role: 'all', is_published: true, published_at: now, updated_at: now };
  catalog.forEach((record, index) => {
    const local = videoByExercise.get(record.id);
    featureOps.push({
      updateOne: {
        filter: { feature: 'exercise_catalog', content_key: record.id, locale: 'fr' },
        update: {
          $set: {
            feature: 'exercise_catalog',
            content_key: record.id,
            ...featureBase,
            sort_order: index,
            payload: catalogPayload(record, local ? {
              url: `/media/videos/${path.basename(local.local_file)}`,
              attribution: local.attribution,
              license: local.license,
              licenseUrl: local.license_url,
              author: local.author,
              sha256: local.sha256,
            } : null),
          },
        },
        upsert: true,
      },
    });
  });
  HOME_CATEGORIES.forEach((category, index) => {
    featureOps.push({
      updateOne: {
        filter: { feature: 'home_categories', content_key: `category_${index}`, locale: 'fr' },
        update: {
          $set: {
            feature: 'home_categories',
            content_key: `category_${index}`,
            ...featureBase,
            sort_order: index,
            payload: category,
          },
        },
        upsert: true,
      },
    });
  });
  (nutrition.curated_dishes || []).forEach((dish, index) => {
    featureOps.push({
      updateOne: {
        filter: { feature: 'tunisian_dishes', content_key: dish.id, locale: 'fr' },
        update: {
          $set: {
            feature: 'tunisian_dishes',
            content_key: dish.id,
            ...featureBase,
            sort_order: index,
            payload: { name: dish.name },
          },
        },
        upsert: true,
      },
    });
  });
  CAMPAIGNS.forEach((campaign, index) => {
    featureOps.push({
      updateOne: {
        filter: { feature: 'campaigns', content_key: campaign.contentKey, locale: 'fr' },
        update: {
          $set: {
            feature: 'campaigns',
            content_key: campaign.contentKey,
            ...featureBase,
            sort_order: index,
            published_at: new Date(now.getTime() - 24 * 3600 * 1000),
            expires_at: new Date(now.getTime() + 365 * 24 * 3600 * 1000),
            payload: campaign.payload,
          },
        },
        upsert: true,
      },
    });
  });
  if (featureOps.length) await db.collection('feature_content').bulkWrite(featureOps, { ordered: false });

  // Videos
  if ((videoCatalog.items || []).length) {
    await db.collection('videos').deleteMany({ video_id: { $exists: false } });
    const videoOps = videoCatalog.items.map((item) => ({
      updateOne: {
        filter: { video_id: item.video_id },
        update: {
          $set: {
            video_id: item.video_id,
            wger_exercise_id: item.wger_exercise_id,
            catalog_match: item.catalog_match === true,
            exercise_id: item.exercise_id,
            exercise_name: item.exercise_name || '',
            exercise_name_fr: item.exercise_name_fr || '',
            title: item.exercise_name_fr || item.exercise_name || '',
            category: item.category || '',
            primary_muscles: item.primary_muscles || [],
            difficulty: item.difficulty || '',
            url: item.url,
            local_url: item.local_file ? `/media/videos/${path.basename(item.local_file)}` : null,
            local_file: item.local_file || null,
            duration_seconds: item.duration_seconds ?? null,
            width: item.width ?? null,
            height: item.height ?? null,
            bytes: item.bytes ?? null,
            sha256: item.sha256 || null,
            license: item.license || '',
            license_url: item.license_url || '',
            license_id: item.license_id ?? null,
            author: item.author || '',
            attribution: item.attribution || '',
            source: item.source || 'wger',
            source_url: item.source_url || item.url,
            is_main: item.is_main === true,
            wger_is_main: item.wger_is_main === true,
            split: item.split || null,
            updatedAt: now,
          },
        },
        upsert: true,
      },
    }));
    await db.collection('videos').bulkWrite(videoOps, { ordered: false });
  }

  // Admin user
  let adminCreated = false;
  if (config.adminEmail && config.adminPassword) {
    const existing = await db.collection('users').findOne({ email: config.adminEmail.toLowerCase() });
    if (!existing) {
      const passwordHash = await bcrypt.hash(config.adminPassword, 10);
      await db.collection('users').insertOne({
        idUtilisateur: crypto.randomUUID(),
        nom: 'Admin',
        prenom: 'Sport Energy',
        email: config.adminEmail.toLowerCase(),
        passwordHash,
        role: 'Administrator',
        createdAt: now,
        isActive: true,
        preferences: {},
      });
      adminCreated = true;
    }
  }

  // Demo professional accounts so coach / nutritionist / doctor scenarios have
  // real directory data (idempotent: existing accounts are left untouched).
  const demoProfessionals = [
    { email: 'coach@sportenergy.tn', nom: 'Ben Ali', prenom: 'Yassine', role: 'Coach', bio: 'Coach sportif certifié — force et préparation physique.' },
    { email: 'nutritionniste@sportenergy.tn', nom: 'Trabelsi', prenom: 'Ines', role: 'Nutritionniste', bio: 'Diététicienne spécialisée en nutrition sportive.' },
    { email: 'docteur@sportenergy.tn', nom: 'Gharbi', prenom: 'Mehdi', role: 'Doctor', bio: 'Médecin du sport — suivi des blessures et de la récupération.' },
    { email: 'sarah@sportenergy.tn', nom: 'Mansouri', prenom: 'Sarah', role: 'Athlete', height: 168, weight: 62, age: 26, gender: 'Female' },
    { email: 'karim@sportenergy.tn', nom: 'Jaziri', prenom: 'Karim', role: 'Athlete', height: 180, weight: 78, age: 29, gender: 'Male' },
    { email: 'nour@sportenergy.tn', nom: 'Haddad', prenom: 'Nour', role: 'Athlete', height: 162, weight: 55, age: 24, gender: 'Female' },
  ];
  let demoAccountsCreated = 0;
  if (config.demoAccountsEnabled && config.demoPassword) {
    const demoHash = await bcrypt.hash(config.demoPassword, 10);
    for (const account of demoProfessionals) {
      const existing = await db.collection('users').findOne({ email: account.email });
      if (existing) continue;
      await db.collection('users').insertOne({
        idUtilisateur: crypto.randomUUID(),
        nom: account.nom,
        prenom: account.prenom,
        email: account.email,
        passwordHash: demoHash,
        role: account.role,
        ...(account.bio ? { bio: account.bio } : {}),
        ...(account.height ? { height: account.height } : {}),
        ...(account.weight ? { weight: account.weight } : {}),
        ...(account.age ? { age: account.age } : {}),
        ...(account.gender ? { gender: account.gender } : {}),
        createdAt: now,
        isActive: true,
        preferences: {},
      });
      demoAccountsCreated += 1;
    }
  }

  const counts = {};
  for (const name of ['users', 'exercises', 'foods', 'videos', 'feature_content', 'publications', 'sessions', 'meal_logs', 'water_tracking']) {
    counts[name] = await db.collection(name).countDocuments();
  }
  console.log('Seed complete:', JSON.stringify({ ...counts, adminCreated }));
  await close();
}

seed().catch(async (err) => {
  console.error('Seed failed:', err.message);
  await close().catch(() => {});
  process.exit(1);
});
