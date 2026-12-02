// @ts-nocheck
// Supabase Edge Function — /ai/calories
// Runtime : Deno (pas Node.js — les erreurs TypeScript dans VS Code sont normales)
// Déployer : supabase functions deploy ai-calories --no-verify-jwt --yes

const OPENROUTER_KEY = Deno.env.get("OPENROUTER_API_KEY") ?? "";
const GROQ_KEY = Deno.env.get("GROQ_API_KEY") ?? "";

const USE_OPENROUTER = OPENROUTER_KEY.length > 0;
const API_KEY = USE_OPENROUTER ? OPENROUTER_KEY : GROQ_KEY;
const BASE_URL = USE_OPENROUTER
  ? "https://openrouter.ai/api/v1"
  : "https://api.groq.com/openai/v1";
const MODEL = USE_OPENROUTER
  ? "baidu/ernie-5.5-flash-preview:free"
  : "llama-3.3-70b-versatile";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, content-type, apikey",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  if (!API_KEY) {
    return new Response(
      JSON.stringify({ error: "Clé API non configurée (OPENROUTER_API_KEY ou GROQ_API_KEY)" }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }

  try {
    const { dishes } = await req.json();
    if (!dishes || !Array.isArray(dishes)) {
      return new Response(
        JSON.stringify({ error: "dishes requis (tableau)" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const dishList = dishes
      .map((d) => `${d.name} (${d.portionG}g)`)
      .join(", ");

    const prompt = `Tu es un expert en nutrition. Analyse les plats suivants et réponds UNIQUEMENT en JSON valide :
{
  "plats": [{"nom": "...", "portions_g": 100, "kcal": 0, "proteines_g": 0, "glucides_g": 0, "lipides_g": 0}],
  "total_kcal": 0,
  "note": "estimation basée sur les portions indiquées"
}
Plats : ${dishList}
Réponds uniquement avec le JSON, sans texte avant ni après.`;

    const fetchHeaders = {
      "Authorization": `Bearer ${API_KEY}`,
      "Content-Type": "application/json",
      ...(USE_OPENROUTER ? { "HTTP-Referer": "https://sportenergy.app", "X-Title": "Sport Energy" } : {}),
    };

    const response = await fetch(`${BASE_URL}/chat/completions`, {
      method: "POST",
      headers: fetchHeaders,
      body: JSON.stringify({
        model: MODEL,
        messages: [{ role: "user", content: prompt }],
        max_tokens: 2048,
        temperature: 0.3,
      }),
    });

    const data = await response.json();
    const result = data.choices?.[0]?.message?.content ?? "";
    const tokensUsed = data.usage?.total_tokens ?? 0;

    return new Response(
      JSON.stringify({ result, cached: false, tokens_used: tokensUsed, provider: USE_OPENROUTER ? "openrouter" : "groq" }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
