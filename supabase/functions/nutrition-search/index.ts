const FDC_API_KEY = Deno.env.get("FDC_API_KEY") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? "";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// La fonction est invokable avec la clé publique : chaque requête doit donc
// prouver une session Supabase valide avant d’interroger les sources externes.
async function verifySession(request: Request): Promise<Response | null> {
  const authorization = request.headers.get("Authorization") ?? "";
  const token = authorization.startsWith("Bearer ")
    ? authorization.slice(7).trim()
    : "";
  if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !token) {
    return jsonResponse({ error: "Authentification requise." }, 401);
  }
  try {
    const verification = await fetch(`${SUPABASE_URL}/auth/v1/user`, {
      headers: {
        Authorization: `Bearer ${token}`,
        apikey: SUPABASE_ANON_KEY,
      },
    });
    if (!verification.ok) {
      return jsonResponse(
        { error: "Session invalide ou expirée." },
        401,
      );
    }
    return null;
  } catch {
    return jsonResponse(
      { error: "Le service d’authentification est indisponible." },
      503,
    );
  }
}

function nutrient(foodNutrients: unknown, id: number): number | null {
  if (!Array.isArray(foodNutrients)) return null;
  const entry = foodNutrients.find((item) => {
    if (!item || typeof item !== "object") return false;
    const value = item as Record<string, unknown>;
    return value.nutrientId === id || value.nutrient?.id === id;
  }) as Record<string, unknown> | undefined;
  const amount = entry?.value ?? entry?.amount;
  return typeof amount === "number" && Number.isFinite(amount) && amount >= 0
    ? amount
    : null;
}

function fdcFood(food: Record<string, unknown>) {
  const id = food.fdcId;
  if (typeof id !== "number") return null;
  return {
    source: "USDA FoodData Central",
    sourceId: String(id),
    name: String(food.description ?? "Aliment sans nom"),
    dataType: String(food.dataType ?? "FDC"),
    sourceUrl: `https://fdc.nal.usda.gov/food/${id}`,
    nutrientsPer100G: {
      energyKcal: nutrient(food.foodNutrients, 1008),
      proteinG: nutrient(food.foodNutrients, 1003),
      carbohydrateG: nutrient(food.foodNutrients, 1005),
      fatG: nutrient(food.foodNutrients, 1004),
    },
  };
}

function openFoodFactsFood(product: Record<string, unknown>, barcode: string) {
  const nutriments = product.nutriments;
  if (!nutriments || typeof nutriments !== "object") return null;
  const values = nutriments as Record<string, unknown>;
  const read = (key: string) => {
    const value = values[key];
    return typeof value === "number" && Number.isFinite(value) && value >= 0
      ? value
      : null;
  };
  const name = [product.product_name, product.brands]
    .filter((value) => typeof value === "string" && value.trim())
    .join(" — ");
  if (!name) return null;
  return {
    source: "Open Food Facts",
    sourceId: barcode,
    name,
    dataType: "Produit emballé, valeurs déclarées par la communauté",
    sourceUrl: `https://world.openfoodfacts.org/product/${barcode}`,
    nutrientsPer100G: {
      energyKcal: read("energy-kcal_100g"),
      proteinG: read("proteins_100g"),
      carbohydrateG: read("carbohydrates_100g"),
      fatG: read("fat_100g"),
    },
  };
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Méthode non prise en charge." }, 405);
  }
  const denial = await verifySession(request);
  if (denial) return denial;

  let body: Record<string, unknown>;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "Corps de requête JSON invalide." }, 400);
  }

  if (body.source === "fdc") {
    const query = body.query;
    if (
      typeof query !== "string" ||
      query.trim().length < 2 ||
      query.trim().length > 120
    ) {
      return jsonResponse({ error: "Recherche USDA invalide." }, 400);
    }
    if (!FDC_API_KEY) {
      return jsonResponse(
        { error: "La clé USDA FoodData Central n’est pas configurée." },
        503,
      );
    }
    try {
      const url = new URL("https://api.nal.usda.gov/fdc/v1/foods/search");
      url.searchParams.set("api_key", FDC_API_KEY);
      const response = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          query: query.trim(),
          dataType: ["Foundation", "SR Legacy", "Survey (FNDDS)"],
          pageSize: 8,
        }),
      });
      if (!response.ok) {
        return jsonResponse({ error: "FoodData Central est indisponible." }, 502);
      }
      const data = await response.json();
      const foods = (Array.isArray(data.foods) ? data.foods : [])
        .map((food: Record<string, unknown>) => fdcFood(food))
        .filter(Boolean);
      return jsonResponse({
        foods,
        attribution:
          "U.S. Department of Agriculture, Agricultural Research Service. FoodData Central, 2019.",
        license: "CC0 1.0",
      });
    } catch {
      return jsonResponse({ error: "FoodData Central est indisponible." }, 502);
    }
  }

  if (body.source === "openfoodfacts") {
    const barcode = body.barcode;
    if (typeof barcode !== "string" || !/^\d{8,14}$/.test(barcode)) {
      return jsonResponse({ error: "Code-barres invalide." }, 400);
    }
    try {
      const response = await fetch(
        `https://world.openfoodfacts.org/api/v3.6/product/${barcode}.json`,
        {
          headers: { "User-Agent": "SportEnergy/1.0" },
        },
      );
      if (!response.ok) {
        return jsonResponse({ error: "Open Food Facts est indisponible." }, 502);
      }
      const data = await response.json();
      const product = data.status === 1 && data.product
        ? openFoodFactsFood(data.product, barcode)
        : null;
      return jsonResponse({
        food: product,
        attribution: "Open Food Facts",
        license: "ODbL / Database Contents License",
        reliability:
          "Données communautaires : vérifie l’étiquette du produit emballé.",
      });
    } catch {
      return jsonResponse({ error: "Open Food Facts est indisponible." }, 502);
    }
  }

  return jsonResponse({ error: "Source nutritionnelle non prise en charge." }, 400);
});
