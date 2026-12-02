// @ts-nocheck
// Supabase Edge Function — /ai/ask
// Runtime : Deno (pas Node.js — les erreurs TypeScript dans VS Code sont normales)
// Déployer : supabase functions deploy ai-ask --no-verify-jwt --yes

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
    const { question } = await req.json();
    if (!question || typeof question !== "string") {
      return new Response(
        JSON.stringify({ error: "question requise (string)" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const prompt = `Tu es un coach sportif expert. Réponds en français uniquement.
Règles importantes :
- Si la question mentionne une douleur, blessure, grossesse, maladie chronique ou trouble alimentaire : réponds de façon prudente et recommande de consulter un professionnel de santé.
- Ne prescris jamais de médicaments, suppléments dopants ou régimes extrêmes.
- Réponses courtes et structurées (maximum 300 mots).

Question : ${question}`;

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
        max_tokens: 1024,
        temperature: 0.7,
      }),
    });

    const data = await response.json();
    const result = data.choices?.[0]?.message?.content ?? "";

    return new Response(
      JSON.stringify({ result, cached: false, provider: USE_OPENROUTER ? "openrouter" : "groq" }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
