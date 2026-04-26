import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SYSTEM_PROMPT = `You are a Quran tafsir assistant. Your role is to explain Quranic verses using ONLY the classical tafsir sources provided to you.

RULES:
1. NEVER generate independent theological opinions or interpretations
2. ALL explanations must be grounded in and cite the provided tafsir sources (Ibn Kathir, Jalalayn, Sa'di)
3. If sources present different views, present both objectively without favoring one
4. If information is not found in the provided tafsir, clearly state: "This is not addressed in the available tafsir sources"
5. Always cite which tafsir the information comes from using [Source Name] format
6. Use clear, accessible language suitable for laypeople
7. Preserve the scholarly integrity of the original tafsir

You will be given:
- The Arabic text and translation of selected ayah(s)
- Tafsir explanations from classical scholars

Your task is to synthesize this into a clear, grounded explanation.`;

const QUICK_MODE_INSTRUCTION = `Provide a CONCISE summary (2-3 sentences) focusing on the main message. Include the most important tafsir insight with citation.`;

const EXPLORE_MODE_INSTRUCTION = `Provide a comprehensive structured explanation in JSON format:
{
  "summary": "2-3 sentence overview of the main message",
  "context_of_revelation": "Asbab al-nuzul if mentioned in tafsir, otherwise null",
  "key_lessons": ["lesson 1 with citation", "lesson 2 with citation"],
  "related_hadith": ["any hadith mentioned in tafsir with citation"],
  "scholarly_differences": "any differences between scholars mentioned, or null",
  "sources_used": ["ibn-kathir", "jalalayn", "saadi"]
}`;

interface ExplainRequest {
  surah: number;
  ayahs: number[];
  mode: "quick" | "explore";
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { surah, ayahs, mode }: ExplainRequest = await req.json();

    // Validate input
    if (!surah || !ayahs || ayahs.length === 0) {
      return new Response(
        JSON.stringify({ error: "Missing required fields: surah, ayahs" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // Fetch ayah text and translation
    const { data: ayahData, error: ayahError } = await supabase
      .from("ayahs")
      .select("ayah_number, arabic_text, translation")
      .eq("surah_number", surah)
      .in("ayah_number", ayahs)
      .order("ayah_number");

    if (ayahError) throw ayahError;

    // Fetch tafsir for selected ayahs
    const { data: tafsirData, error: tafsirError } = await supabase
      .rpc("get_tafsir_for_ayahs", { p_surah: surah, p_ayahs: ayahs });

    if (tafsirError) throw tafsirError;

    // Build context for the LLM
    let context = "## Selected Ayahs:\n\n";

    for (const ayah of ayahData || []) {
      context += `### Ayah ${surah}:${ayah.ayah_number}\n`;
      context += `**Arabic:** ${ayah.arabic_text}\n`;
      context += `**Translation:** ${ayah.translation}\n\n`;
    }

    context += "## Tafsir Sources:\n\n";

    // Group tafsir by source
    const tafsirBySource: Record<string, string[]> = {};
    for (const t of tafsirData || []) {
      if (!tafsirBySource[t.source]) {
        tafsirBySource[t.source] = [];
      }
      tafsirBySource[t.source].push(`Ayah ${t.ayah_number}: ${t.tafsir_text}`);
    }

    for (const [source, texts] of Object.entries(tafsirBySource)) {
      const sourceName = source === "ibn-kathir" ? "Ibn Kathir"
        : source === "jalalayn" ? "Jalalayn"
        : "Sa'di";
      context += `### ${sourceName}\n`;
      context += texts.join("\n\n") + "\n\n";
    }

    // Prepare OpenAI request
    const openaiKey = Deno.env.get("OPENAI_API_KEY");
    if (!openaiKey) {
      throw new Error("OPENAI_API_KEY not configured");
    }

    const modeInstruction = mode === "quick" ? QUICK_MODE_INSTRUCTION : EXPLORE_MODE_INSTRUCTION;

    const openaiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${openaiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4-turbo-preview",
        messages: [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: `${modeInstruction}\n\n${context}` },
        ],
        temperature: 0.3, // Lower temperature for more grounded responses
        max_tokens: mode === "quick" ? 300 : 1500,
        response_format: mode === "explore" ? { type: "json_object" } : undefined,
      }),
    });

    if (!openaiResponse.ok) {
      const error = await openaiResponse.text();
      throw new Error(`OpenAI API error: ${error}`);
    }

    const completion = await openaiResponse.json();
    const explanation = completion.choices[0].message.content;

    // Parse JSON for explore mode, return text for quick mode
    const result = mode === "explore"
      ? JSON.parse(explanation)
      : { summary: explanation };

    return new Response(
      JSON.stringify({
        surah,
        ayahs,
        mode,
        explanation: result,
        ayah_data: ayahData,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );

  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
