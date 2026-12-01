// Supabase Edge Function — /ai/ask
// Priorité : OpenRouter (accessible Tunisie) → Groq (fallback)
// Déployer avec : supabase functions deploy ai-ask --yes
// Secrets requis : OPENROUTER_API_KEY ou GROQ_API_KEY

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const OPENROUTER_KEY = Deno.env.get("OPENROUTER_API_KEY") ?? "";
const GROQ_KEY = Deno.env.get("GROQ_API_KEY") ?? "";

const USE_OPENROUTER = OPENROUTER_KEY.length > 0;
const API_KEY = USE_OPENROUTER ? OPENROUTER_KEY : GROQ_KEY;
const BASE_URL = USE_OPENROUTER
  ? "https://openrouter.ai/api/v1"
  : "https://api.groq.com/openai/v1";
const MODEL = USE_OPENROUTER
  ? "meta-llama/llama-3.3-70b-instruct"
  : "llama-3.3-70b-versatile";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, content-type, apikey",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  if (!API_KEY) {
    return new Response(
      JSON.stringify({ error: "Clé API non configurée. Ajoutez OPENROUTER_API_KEY comme secret Supabase." }),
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

    const fetchHeaders: Record<string, string> = {
      "Authorization": `Bearer ${API_KEY}`,
      "Content-Type": "application/json",
    };
    if (USE_OPENROUTER) {
      fetchHeaders["HTTP-Referer"] = "https://sportenergy.app";
      fetchHeaders["X-Title"] = "Sport Energy";
    }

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
    const provider = USE_OPENROUTER ? "openrouter" : "groq";

    return new Response(
      JSON.stringify({ result, cached: false, provider }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
