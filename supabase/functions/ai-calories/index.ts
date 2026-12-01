// Supabase Edge Function — /ai/calories
// Deploy: supabase functions deploy ai-calories
// Required env var in Supabase: GROQ_API_KEY

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const GROQ_API_KEY = Deno.env.get("GROQ_API_KEY") ?? "";
const MODEL = "llama-3.3-70b-versatile";

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "authorization, content-type",
      },
    });
  }

  try {
    const { dishes } = await req.json();
    if (!dishes || !Array.isArray(dishes)) {
      return new Response(JSON.stringify({ error: "dishes requis" }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }

    const dishList = dishes
      .map((d: any) => `${d.name} (${d.portionG}g)`)
      .join(", ");

    const prompt = `Tu es un expert en nutrition. Analyse les plats suivants et réponds UNIQUEMENT en JSON valide :
{
  "plats": [{"nom": "...", "portions_g": 100, "kcal": 0, "proteines_g": 0, "glucides_g": 0, "lipides_g": 0}],
  "total_kcal": 0,
  "note": "estimation basée sur les portions indiquées"
}
Plats : ${dishList}`;

    const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${GROQ_API_KEY}`,
        "Content-Type": "application/json",
      },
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
      JSON.stringify({ result, cached: false, tokens_used: tokensUsed }),
      { headers: { "Content-Type": "application/json" } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
});
