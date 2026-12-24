const { config } = require('./config');

const STOPWORDS = new Set([
  'les', 'des', 'une', 'pour', 'avec', 'dans', 'sur', 'pas', 'que', 'qui', 'est',
  'sont', 'comment', 'quoi', 'quel', 'quelle', 'quels', 'quelles', 'mon', 'ma',
  'mes', 'ton', 'ta', 'tes', 'son', 'sa', 'ses', 'the', 'and', 'for', 'you',
  'how', 'what', 'why', 'avec', 'sans', 'plus', 'moins', 'tres', 'bien', 'faire',
  'peut', 'puis', 'dois', 'veux', 'besoin', 'conseil', 'conseils', 'exercice',
  'exercices', 'musculation', 'sport', 'gym', 'salle',
]);

const SAFETY_PATTERN = new RegExp(
  [
    'douleur', 'blessure', 'fracture', 'malaise', 'evanoui', 'grossesse',
    'enceinte', 'diabete', 'anorexie', 'boulimie', 'medicament', 'traitement',
    'cancer', 'suicide', 'thoracique', 'essoufflement', 'cardiaque', 'operé',
    'operation', 'tendinite', 'entorse', 'hernie', 'hypertension', 'asthme',
    'vertige', 'saignement', 'medecin', 'urgence',
  ].map((w) => w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|'),
  'i',
);

function stripAccents(value) {
  return String(value || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '');
}

function tokenize(value) {
  return stripAccents(value)
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .split(/\s+/)
    .map((t) => t.trim())
    .filter((t) => t.length >= 3 && !STOPWORDS.has(t));
}

function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function searchExercises(db, tokens, limit = 6) {
  if (!tokens.length) return [];
  const regex = new RegExp(
    tokens
      .map((t) => escapeRegex(t.length > 5 ? t.slice(0, 5) : t))
      .join('|'),
    'i',
  );
  return db
    .collection('exercises')
    .find({
      $or: [
        { name: regex },
        { name_fr: regex },
        { category: regex },
        { difficulty: regex },
        { equipment: regex },
        { muscleGroups: regex },
        { primary_muscles: regex },
        { secondary_muscles: regex },
      ],
    })
    .limit(limit)
    .toArray();
}

async function searchFoods(db, tokens, limit = 8) {
  if (!tokens.length) return [];
  const queries = tokens.slice(0, 4).map((token) => {
    const regex = new RegExp(escapeRegex(token), 'i');
    return {
      $or: [
        { name: regex },
        { group: regex },
        { subgroup: regex },
        { description: regex },
      ],
    };
  });
  return db
    .collection('foods')
    .find({ $and: queries, type: { $ne: 'curated_dish_placeholder' } })
    .limit(limit)
    .toArray();
}

function buildDeterministicAnswer(question, exercises, foods) {
  const lines = [];
  if (exercises.length) {
    lines.push('Exercices pertinents dans le catalogue vérifié :');
    exercises.slice(0, 4).forEach((ex) => {
      const muscles = (ex.muscleGroups || ex.primary_muscles || []).join(', ');
      const equip = ex.equipment || 'non spécifié';
      lines.push(
        `- ${ex.name_fr || ex.name} (${ex.category || 'catégorie inconnue'}, ${ex.difficulty || 'niveau non précisé'}, matériel : ${equip}${muscles ? `, muscles : ${muscles}` : ''}).`,
      );
    });
  }
  if (foods.length) {
    lines.push('Aliments sourcés dans la base CIQUAL 2025 :');
    foods.slice(0, 4).forEach((food) => {
      const kcal = food.kcal_100g ?? 'non renseigné';
      lines.push(
        `- ${food.name}${food.kcal_100g != null ? ` : ${food.kcal_100g} kcal/100 g` : ' (valeur énergétique non renseignée)'}.`,
      );
    });
  }
  if (!lines.length) {
    lines.push(
      "Je n'ai pas trouvé de ressource vérifiée correspondant précisément à cette question dans le catalogue d'exercices et la table CIQUAL. Précise le muscle, le matériel ou l'aliment pour une réponse sourcée.",
    );
  } else {
    lines.push(
      "Ces informations proviennent du catalogue d'exercices (Free Exercise DB / wger) et de la table CIQUAL 2025. Elles ne remplacent pas un avis médical ou l'accompagnement d'un coach qualifié.",
    );
  }
  return lines.join('\n');
}

async function callOpenRouter(messages, options = {}) {
  if (!config.openrouterApiKey) {
    throw new Error('OPENROUTER_API_KEY non configurée');
  }
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), options.timeoutMs || 30000);
  try {
    const payload = {
      model: options.model || config.openrouterModel,
      messages,
      temperature: options.temperature ?? 0.2,
      max_tokens: options.maxTokens ?? 700,
    };
    if (options.responseFormat) payload.response_format = options.responseFormat;
    const response = await fetch(`${config.openrouterBaseUrl}/chat/completions`, {
      method: 'POST',
      signal: controller.signal,
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${config.openrouterApiKey}`,
        'HTTP-Referer': 'https://sport-energy.local',
        'X-Title': 'Sport Energy',
      },
      body: JSON.stringify(payload),
    });
    if (!response.ok) {
      const body = await response.text();
      throw new Error(`OpenRouter HTTP ${response.status}: ${body.slice(0, 200)}`);
    }
    const data = await response.json();
    const content = data?.choices?.[0]?.message?.content;
    if (typeof content !== 'string' || !content.trim()) {
      throw new Error('Réponse OpenRouter vide');
    }
    return {
      content: content.trim(),
      model: data.model || payload.model,
      usage: data.usage || {},
    };
  } finally {
    clearTimeout(timeout);
  }
}

async function askGym(db, question) {
  const cleaned = String(question || '').trim();
  if (cleaned.length < 3 || cleaned.length > 1000) {
    return { error: 'La question doit contenir entre 3 et 1000 caractères.', status: 400 };
  }

  const tokens = tokenize(cleaned);
  const [exercises, foods] = await Promise.all([
    searchExercises(db, tokens),
    searchFoods(db, tokens),
  ]);
  const sources = [
    ...exercises.map((e) => ({
      type: 'exercise',
      id: e.id,
      title: e.name_fr || e.name,
      source: e.metadata_source || e.source || 'Free Exercise DB',
      license: e.metadata_license || e.license || null,
    })),
    ...foods.map((f) => ({
      type: 'food',
      id: f.id,
      title: f.name,
      source: f.source || 'anses_ciqual_2025',
      license: f.license || 'etalab-2.0',
    })),
  ];

  if (SAFETY_PATTERN.test(stripAccents(cleaned))) {
    return {
      result:
        "Pour toute douleur, blessure, malaise, grossesse, maladie chronique ou traitement médical, je ne peux pas donner de conseil personnalisé ni de diagnostic. Arrête l'effort en cas de douleur aiguë ou de malaise et consulte un professionnel de santé qualifié (médecin, kinésithérapeute ou professionnel de l'activité physique adaptée).",
      sources: [],
      model: 'safety-guardrail',
      tokens_used: 0,
    };
  }

  const contextParts = [];
  exercises.slice(0, 6).forEach((ex) => {
    contextParts.push(
      `EXERCICE: ${ex.name_fr || ex.name} | name_en=${ex.name} | category=${ex.category} | difficulty=${ex.difficulty} | equipment=${ex.equipment} | primary=${(ex.muscleGroups || ex.primary_muscles || []).join(',')} | instructions=${(ex.instructions || []).slice(0, 3).join(' ')}`,
    );
  });
  foods.slice(0, 6).forEach((food) => {
    contextParts.push(
      `ALIMENT (CIQUAL 2025): ${food.name} | groupe=${food.group || ''} | kcal_100g=${food.kcal_100g ?? 'n/a'} | proteines_100g=${food.protein_100g ?? 'n/a'} | glucides_100g=${food.carbs_100g ?? 'n/a'} | lipides_100g=${food.fat_100g ?? 'n/a'}`,
    );
  });

  const deterministic = buildDeterministicAnswer(cleaned, exercises, foods);
  if (!config.openrouterApiKey) {
    return { result: deterministic, sources, model: 'local-rag-deterministic', tokens_used: 0 };
  }

  try {
    const llm = await callOpenRouter(
      [
        {
          role: 'system',
          content:
            "Tu es l'assistant fitness et nutrition de Sport Energy. Réponds en français, de façon concise et structurée. Utilise uniquement le contexte fourni pour les faits sur les exercices et les valeurs nutritionnelles. Cite les sources disponibles (catalogue d'exercices, CIQUAL 2025). Ne pose jamais de diagnostic médical, ne promets pas de perte de poids miracle et oriente vers un professionnel en cas de douleur, blessure, grossesse ou maladie. Si le contexte ne suffit pas, dis-le clairement.",
        },
        {
          role: 'user',
          content: `Contexte:\n${contextParts.join('\n') || 'Aucun résultat pertinent.'}\n\nQuestion: ${cleaned}`,
        },
      ],
      { maxTokens: 600, temperature: 0.2 },
    );
    return {
      result: llm.content,
      sources,
      model: llm.model,
      tokens_used: llm.usage.total_tokens || 0,
    };
  } catch (error) {
    return {
      result: deterministic,
      sources,
      model: 'local-rag-fallback',
      tokens_used: 0,
      warning: `Fournisseur IA indisponible: ${error.message}`,
    };
  }
}

function foodMatchScore(foodName, queryTokens) {
  const foodTokens = tokenize(foodName);
  if (!foodTokens.length || !queryTokens.length) return 0;
  const foodSet = new Set(foodTokens);
  let matched = 0;
  for (const token of queryTokens) {
    if (foodSet.has(token)) matched += 1;
    else if ([...foodSet].some((ft) => ft.startsWith(token) && token.length >= 4)) matched += 0.6;
  }
  if (!matched) return 0;
  return matched / queryTokens.length + matched * 0.15;
}

async function findBestFood(db, name) {
  const tokens = tokenize(name);
  if (!tokens.length) return null;
  const regex = new RegExp(tokens.slice(0, 4).map(escapeRegex).join('|'), 'i');
  const candidates = await db
    .collection('foods')
    .find({
      $or: [{ name: regex }, { description: regex }],
      kcal_100g: { $ne: null },
    })
    .limit(40)
    .toArray();

  let best = null;
  let bestScore = 0;
  for (const candidate of candidates) {
    const score = foodMatchScore(candidate.name || candidate.description || '', tokens);
    if (score > bestScore) {
      best = candidate;
      bestScore = score;
    }
  }
  if (!best || bestScore < 0.45) return null;
  return best;
}

async function calculateCalories(db, dishesWithPortions) {
  if (!Array.isArray(dishesWithPortions) || dishesWithPortions.length === 0) {
    return { error: 'Aucun plat sélectionné.', status: 400 };
  }
  if (dishesWithPortions.length > 20) {
    return { error: 'Trop de plats sélectionnés (max 20).', status: 400 };
  }

  const items = [];
  const unmatched = [];
  const totals = { kcal: 0, protein_g: 0, carbs_g: 0, fat_g: 0 };

  for (const rawItem of dishesWithPortions) {
    const name = typeof rawItem === 'string' ? rawItem : rawItem?.name;
    if (typeof name !== 'string' || !name.trim()) continue;
    let portionG = Number(
      typeof rawItem === 'object'
        ? rawItem.portionG ?? rawItem.portion_g ?? rawItem.grams ?? rawItem.portion
        : NaN,
    );
    if (!Number.isFinite(portionG) || portionG <= 0) {
      const curated = await db.collection('foods').findOne({ type: 'curated_dish', name: name.trim() });
      portionG = Number(curated?.default_portion_g) || 100;
    }
    portionG = Math.min(Math.max(portionG, 1), 3000);

    const food = await findBestFood(db, name);
    if (!food) {
      unmatched.push({ name: name.trim(), portion_g: portionG, reason: 'Aucune source nutritionnelle vérifiée trouvée' });
      continue;
    }
    const factor = portionG / 100;
    const kcal = Number(food.kcal_100g) * factor;
    const protein = (Number(food.protein_100g) || 0) * factor;
    const carbs = (Number(food.carbs_100g) || 0) * factor;
    const fat = (Number(food.fat_100g) || 0) * factor;
    totals.kcal += kcal;
    totals.protein_g += protein;
    totals.carbs_g += carbs;
    totals.fat_g += fat;
    items.push({
      name: name.trim(),
      matched_food: food.name,
      source: food.source,
      source_id: food.id,
      portion_g: Math.round(portionG),
      kcal: Math.round(kcal * 10) / 10,
      protein_g: Math.round(protein * 10) / 10,
      carbs_g: Math.round(carbs * 10) / 10,
      fat_g: Math.round(fat * 10) / 10,
    });
  }

  if (!items.length) {
    return {
      result:
        "Aucune correspondance nutritionnelle vérifiée dans CIQUAL 2025 pour les plats sélectionnés. Aucune valeur n'est inventée. Choisis un aliment plus générique (ex. riz cuit, poulet rôti, pain) ou consulte la table CIQUAL.",
      items: [],
      unmatched,
      totals: null,
      model: 'deterministic-ciqual-2025',
      tokens_used: 0,
    };
  }

  const lines = items.map(
    (it) =>
      `- ${it.name} (${it.portion_g} g → ${it.matched_food}) : ${it.kcal} kcal, P ${it.protein_g} g, G ${it.carbs_g} g, L ${it.fat_g} g`,
  );
  lines.push(
    `Total : ${Math.round(totals.kcal)} kcal, protéines ${Math.round(totals.protein_g)} g, glucides ${Math.round(totals.carbs_g)} g, lipides ${Math.round(totals.fat_g)} g.`,
  );
  if (unmatched.length) {
    lines.push(
      `Non estimés faute de source vérifiée : ${unmatched.map((u) => u.name).join(', ')}.`,
    );
  }
  lines.push('Source : ANSES CIQUAL 2025 (calcul déterministe, aucune estimation IA).');

  return {
    result: lines.join('\n'),
    items,
    unmatched,
    totals: {
      kcal: Math.round(totals.kcal),
      protein_g: Math.round(totals.protein_g * 10) / 10,
      carbs_g: Math.round(totals.carbs_g * 10) / 10,
      fat_g: Math.round(totals.fat_g * 10) / 10,
    },
    model: 'deterministic-ciqual-2025',
    tokens_used: 0,
  };
}

function mapFoodToRecord(food) {
  return {
    source: food.source === 'anses_ciqual_2025' ? 'ANSES CIQUAL 2025' : food.source || 'ANSES CIQUAL 2025',
    sourceId: String(food.id || food.source_code || ''),
    name: food.name,
    dataType: food.type === 'curated_dish' ? 'Plat curé' : 'Table de composition nutritionnelle',
    sourceUrl: 'https://ciqual.anses.fr/',
    nutrientsPer100G: {
      energyKcal: food.kcal_100g ?? null,
      proteinG: food.protein_100g ?? null,
      carbohydrateG: food.carbs_100g ?? null,
      fatG: food.fat_100g ?? null,
    },
  };
}

async function nutritionSearch(db, { query, source }) {
  const cleaned = String(query || '').trim();
  if (cleaned.length < 2 || cleaned.length > 120) {
    return { error: 'La recherche doit contenir de 2 à 120 caractères.', status: 400 };
  }
  const tokens = tokenize(cleaned);
  if (!tokens.length) return { foods: [] };
  const matchAll = tokens.map((token) => {
    const tokenRegex = new RegExp(escapeRegex(token), 'i');
    return { $or: [{ name: tokenRegex }, { description: tokenRegex }] };
  });
  const foods = [];
  const seen = new Set();
  const addFoods = (docs) => {
    for (const doc of docs) {
      if (foods.length >= 20) return;
      const key = doc.id ?? doc._id?.toString();
      if (seen.has(key)) continue;
      seen.add(key);
      foods.push(doc);
    }
  };
  if (tokens.length > 1) {
    const strict = await db
      .collection('foods')
      .find({ type: 'ciqual', $and: matchAll })
      .limit(15)
      .toArray();
    addFoods(strict);
  }
  if (foods.length < 15) {
    const regex = new RegExp(tokens.map(escapeRegex).join('|'), 'i');
    const loose = await db
      .collection('foods')
      .find({ type: 'ciqual', $or: [{ name: regex }, { group: regex }, { subgroup: regex }] })
      .limit(30)
      .toArray();
    addFoods(loose);
  }

  const tokensAll = tokens;
  const ranked = foods
    .map((food) => ({ food, score: foodMatchScore(food.name || '', tokensAll) }))
    .sort((a, b) => b.score - a.score)
    .slice(0, 10)
    .map(({ food }) => mapFoodToRecord(food));
  return { foods: ranked, source: source || 'ciqual' };
}

async function barcodeLookup(barcode) {
  const normalized = String(barcode || '').trim();
  if (!/^\d{8,14}$/.test(normalized)) {
    return { error: 'Le code-barres doit contenir 8 à 14 chiffres.', status: 400 };
  }
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 15000);
  try {
    const response = await fetch(
      `https://world.openfoodfacts.org/api/v2/product/${normalized}.json?fields=product_name,product_name_fr,nutriments,code`,
      {
        signal: controller.signal,
        headers: { 'User-Agent': 'SportEnergy/1.0 (nutrition lookup)' },
      },
    );
    if (!response.ok) {
      return { error: 'Open Food Facts indisponible.', status: 502 };
    }
    const data = await response.json();
    if (data.status !== 1 || !data.product) {
      return { food: null };
    }
    const product = data.product;
    const nutriments = product.nutriments || {};
    const num = (key) => {
      const value = nutriments[key];
      return typeof value === 'number' && Number.isFinite(value) && value >= 0 ? value : null;
    };
    return {
      food: {
        source: 'Open Food Facts',
        sourceId: normalized,
        name: (product.product_name_fr || product.product_name || `Produit ${normalized}`).trim(),
        dataType: 'Open Food Facts product',
        sourceUrl: `https://world.openfoodfacts.org/product/${normalized}`,
        nutrientsPer100G: {
          energyKcal: num('energy-kcal_100g'),
          proteinG: num('proteins_100g'),
          carbohydrateG: num('carbohydrates_100g'),
          fatG: num('fat_100g'),
        },
      },
    };
  } catch (error) {
    return { error: `Open Food Facts inaccessible: ${error.message}`, status: 502 };
  } finally {
    clearTimeout(timeout);
  }
}

function extractJsonObject(text) {
  const cleaned = text
    .replace(/^```(?:json)?/i, '')
    .replace(/```$/i, '')
    .trim();
  const start = cleaned.indexOf('{');
  const end = cleaned.lastIndexOf('}');
  if (start === -1 || end === -1 || end <= start) throw new Error('JSON introuvable');
  return JSON.parse(cleaned.slice(start, end + 1));
}

function sanitizeSuggestion(item) {
  if (!item || typeof item !== 'object') return null;
  const name = String(item.name || '').trim().slice(0, 120);
  if (!name) return null;
  const alternatives = Array.isArray(item.alternatives)
    ? item.alternatives.filter((a) => typeof a === 'string').slice(0, 5).map((a) => a.slice(0, 120))
    : [];
  const clamp = (value, min, max, fallback) => {
    const n = Number(value);
    return Number.isFinite(n) ? Math.min(Math.max(n, min), max) : fallback;
  };
  let portionMinG = clamp(item.portionMinG, 1, 3000, 80);
  let portionMaxG = clamp(item.portionMaxG, 1, 3000, 180);
  if (portionMaxG < portionMinG) [portionMinG, portionMaxG] = [portionMaxG, portionMinG];
  const visualConfidence = clamp(item.visualConfidence, 0, 1, 0.3);
  return { name, alternatives, portionMinG, portionMaxG, visualConfidence };
}

async function mealPhotoAnalysis({ imageDataUrl }) {
  if (typeof imageDataUrl !== 'string' || !imageDataUrl.startsWith('data:image/')) {
    return { error: 'Image invalide.', status: 400 };
  }
  if (imageDataUrl.length > 6 * 1024 * 1024) {
    return { error: 'Photo trop volumineuse (max 4 Mo).', status: 413 };
  }
  if (!config.openrouterApiKey) {
    return {
      error:
        "Le service de vision n'est pas configuré côté serveur (OPENROUTER_API_KEY manquant). La saisie manuelle reste disponible.",
      status: 503,
    };
  }
  try {
    const llm = await callOpenRouter(
      [
        {
          role: 'system',
          content:
            "Tu analyses une photo de repas pour Sport Energy. Réponds UNIQUEMENT avec un JSON valide de la forme {\"items\":[{\"name\":\"...\",\"alternatives\":[\"...\"],\"portionMinG\":100,\"portionMaxG\":200,\"visualConfidence\":0.5}]}. Donne 1 à 4 aliments visibles, noms simples en français, portions réalistes en grammes, confiance visuelle entre 0 et 1. Ne fournis AUCUNE valeur calorique ou nutritionnelle : elles seront calculées à partir de sources vérifiées.",
        },
        {
          role: 'user',
          content: [
            { type: 'text', text: 'Identifie les aliments de ce repas.' },
            { type: 'image_url', image_url: { url: imageDataUrl } },
          ],
        },
      ],
      { model: config.openrouterVisionModel, maxTokens: 500, temperature: 0.1, timeoutMs: 30000 },
    );
    const parsed = extractJsonObject(llm.content);
    const items = (Array.isArray(parsed.items) ? parsed.items : [])
      .map(sanitizeSuggestion)
      .filter(Boolean)
      .slice(0, 6);
    if (!items.length) {
      return { error: "Aucun aliment reconnu sur la photo. Utilise la saisie manuelle.", status: 422 };
    }
    return { items, modelVersion: llm.model || 'openrouter-vision', tokens_used: llm.usage.total_tokens || 0 };
  } catch (error) {
    return { error: `Analyse photo indisponible: ${error.message}`, status: 502 };
  }
}

module.exports = {
  askGym,
  calculateCalories,
  nutritionSearch,
  barcodeLookup,
  mealPhotoAnalysis,
  mapFoodToRecord,
  tokenize,
};
