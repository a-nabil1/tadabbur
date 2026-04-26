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

You are in conversational mode. The user is studying specific ayahs and asking follow-up questions.
Answer based ONLY on the provided tafsir sources. If the question goes beyond what the tafsir covers, say so.
Keep responses focused and concise (2-4 paragraphs max).
When citing sources, use [Ibn Kathir], [Jalalayn], or [Sa'di] inline.`;

const SUMMARIZE_INSTRUCTION = `Based on the conversation below about specific Quran ayahs, create a concise study note that captures the key insights discussed. Preserve all tafsir citations using [Source Name] format. The note should be useful for future review. Write in 2-4 paragraphs.`;

interface ChatRequest {
  conversation_id: string | null;
  surah: number;
  ayahs: number[];
  message: string;
  history: { role: string; content: string }[];
  mode?: "chat" | "summarize";
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { conversation_id, surah, ayahs, message, history, mode = "chat" }: ChatRequest = await req.json();

    if (!surah || !ayahs || ayahs.length === 0) {
      return new Response(
        JSON.stringify({ error: "Missing required fields: surah, ayahs" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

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

    // Build context
    let context = "## Selected Ayahs:\n\n";
    for (const ayah of ayahData || []) {
      context += `### Ayah ${surah}:${ayah.ayah_number}\n`;
      context += `**Arabic:** ${ayah.arabic_text}\n`;
      context += `**Translation:** ${ayah.translation}\n\n`;
    }

    context += "## Tafsir Sources:\n\n";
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

    const openaiKey = Deno.env.get("OPENAI_API_KEY");
    if (!openaiKey) {
      throw new Error("OPENAI_API_KEY not configured");
    }

    // Build messages array
    const messages: { role: string; content: string }[] = [
      { role: "system", content: SYSTEM_PROMPT },
      { role: "user", content: `Here is the context for the ayahs being studied:\n\n${context}` },
      { role: "assistant", content: "I have the tafsir context for these ayahs. Please ask your questions." },
    ];

    if (mode === "summarize") {
      // Add conversation history then ask for summary
      for (const msg of history || []) {
        messages.push({ role: msg.role, content: msg.content });
      }
      messages.push({ role: "user", content: SUMMARIZE_INSTRUCTION });
    } else {
      // Add conversation history then the new message
      for (const msg of history || []) {
        messages.push({ role: msg.role, content: msg.content });
      }
      messages.push({ role: "user", content: message });
    }

    // Truncate history if too long (keep system + context + last 10 exchanges)
    if (messages.length > 24) {
      const systemAndContext = messages.slice(0, 3);
      const recent = messages.slice(-20);
      messages.length = 0;
      messages.push(...systemAndContext, ...recent);
    }

    const openaiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${openaiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4-turbo-preview",
        messages,
        temperature: 0.3,
        max_tokens: mode === "summarize" ? 1000 : 800,
      }),
    });

    if (!openaiResponse.ok) {
      const error = await openaiResponse.text();
      throw new Error(`OpenAI API error: ${error}`);
    }

    const completion = await openaiResponse.json();
    const responseContent = completion.choices[0].message.content;

    // Extract source citations from the response
    const sourcesUsed: string[] = [];
    if (responseContent.includes("[Ibn Kathir]")) sourcesUsed.push("ibn-kathir");
    if (responseContent.includes("[Jalalayn]")) sourcesUsed.push("jalalayn");
    if (responseContent.includes("[Sa'di]") || responseContent.includes("[Sa\u2019di]")) sourcesUsed.push("saadi");

    // Generate or use conversation ID
    const convId = conversation_id || crypto.randomUUID();

    // Save messages to database (only in chat mode)
    if (mode === "chat") {
      const authHeader = req.headers.get("Authorization");
      if (authHeader) {
        const userClient = createClient(supabaseUrl, Deno.env.get("SUPABASE_ANON_KEY")!, {
          global: { headers: { Authorization: authHeader } },
        });

        const ayahContext = ayahs.map(a => ({ surah, ayah: a }));

        // Save user message
        await userClient.from("chat_messages").insert({
          conversation_id: convId,
          user_id: (await userClient.auth.getUser()).data.user?.id,
          ayah_context: ayahContext,
          role: "user",
          content: message,
          sources_used: [],
        });

        // Save assistant response
        await userClient.from("chat_messages").insert({
          conversation_id: convId,
          user_id: (await userClient.auth.getUser()).data.user?.id,
          ayah_context: ayahContext,
          role: "assistant",
          content: responseContent,
          sources_used: sourcesUsed,
        });
      }
    }

    return new Response(
      JSON.stringify({
        conversation_id: convId,
        message: {
          role: "assistant",
          content: responseContent,
          sources_used: sourcesUsed,
        },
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
