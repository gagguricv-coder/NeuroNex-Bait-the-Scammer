
require("dotenv").config();

const express = require("express");
const cors = require("cors");

const app = express();

app.use(cors());
app.use(express.json({ limit: "10kb" }));

const PORT = 3000;
const GEMINI_MODEL = process.env.GEMINI_MODEL || "gemini-3.8-flash";

let geminiClient = null;

// -----------------------------
// Gemini client
// -----------------------------

async function getGeminiClient() {
  if (!process.env.GEMINI_API_KEY) {
    throw new Error("GEMINI_API_KEY missing in .env file");
  }

  if (!geminiClient) {
    const { GoogleGenAI } = await import("@google/genai");

    geminiClient = new GoogleGenAI({
      apiKey: process.env.GEMINI_API_KEY
    });
  }

  return geminiClient;
}

// -----------------------------
// Risk detection
// -----------------------------

function analyseRisk(message) {
  const text = message.toLowerCase();

  const highRiskWords = [
    "otp",
    "upi pin",
    "password",
    "cvv",
    "bank details",
    "share your otp",
    "transfer money",
    "send money",
    "account blocked",
    "urgent payment"
  ];

  const mediumRiskWords = [
    "verify account",
    "click here",
    "claim now",
    "kyc",
    "prize",
    "reward",
    "suspended",
    "urgent",
    "limited time"
  ];

  if (highRiskWords.some(word => text.includes(word))) {
    return {
      score: 85,
      level: "HIGH",
      warning: "Danger! Sensitive information or payment request detected."
    };
  }

  if (
    mediumRiskWords.some(word => text.includes(word)) ||
    /https?:\/\/|www\./i.test(text)
  ) {
    return {
      score: 50,
      level: "MEDIUM",
      warning: "Suspicious message. Verify the sender before responding."
    };
  }

  return {
    score: 5,
    level: "LOW",
    warning: "No obvious scam indicators detected."
  };
}

// -----------------------------
// Gemini AI conversation
// -----------------------------

async function getGeminiReply(message, risk, research) {
  console.log("Connecting to Gemini...");

  const ai = await getGeminiClient();

  const researchContext = research
    ? JSON.stringify(research).slice(0, 4000)
    : "No live research available.";

  const prompt = `
You are NeuroNex ScamShield, a friendly AI assistant.

Your job:
- Have natural, intelligent conversations.
- Answer normal questions helpfully.
- Explain online scams in simple language.
- Help users stay safe from fraud.
- Give practical examples when asked.
- Be friendly, respectful and conversational.
- Keep answers concise but useful.
- Never request OTP, passwords, UPI PIN, CVV or bank details.
- Never invent facts or claim unverified messages are confirmed scams.

Our risk detection result:
Risk level: ${risk.level}
Risk score: ${risk.score}/100
Warning: ${risk.warning}

Research information:
${researchContext}

User message:
${message}

Respond naturally to the user's actual question.
For suspicious messages, explain the warning and give safety advice.
For ordinary messages, answer normally without unnecessary scam warnings.
`;

  const response = await ai.models.generateContent({
    model: GEMINI_MODEL,
    contents: prompt,
    config: {
      temperature: 0.7,
      maxOutputTokens: 400
    }
  });

  const reply = response.text?.trim();

  if (!reply) {
    throw new Error("Gemini returned an empty response.");
  }

  console.log("Gemini response generated successfully.");

  return reply;
}

// -----------------------------
// Olostep research
// -----------------------------

async function getOlostepAnalysis(message) {
  const apiKey = process.env.OLOSTEP_API_KEY;

  if (!apiKey) {
    throw new Error("Olostep API key missing.");
  }

  const response = await fetch(
    "https://api.olostep.com/v1/answers",
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        task: `Analyze this message for possible online scam indicators.

Message: ${message}

Explain suspicious signs and give practical safety advice.
Do not claim a scam is confirmed without evidence.`
      }),
      signal: AbortSignal.timeout(90000)
    }
  );

  const data = await response.json();

  if (!response.ok) {
    throw new Error(
      `Olostep API error: ${response.status}`
    );
  }

  return {
    result: data.result,
    sources: data.sources || data.result?.sources || [],
    creditsConsumed: data.credits_consumed ?? null
  };
}

// -----------------------------
// Gemini fallback
// -----------------------------

function getFallbackReply(risk) {
  if (risk.level === "HIGH") {
    return "Warning! This message may be dangerous. Never share your OTP, PIN, password or banking details.";
  }

  if (risk.level === "MEDIUM") {
    return "This message looks suspicious. Verify the sender independently and avoid unknown links.";
  }

  return "I'm temporarily unable to connect to the AI assistant. Please try again shortly.";
}

// -----------------------------
// Main chat API
// -----------------------------

app.post("/api/chat", async (req, res) => {
  try {
    const message = req.body?.message?.trim();

    if (!message || message.length > 2000) {
      return res.status(400).json({
        success: false,
        error: "Enter a message (maximum 2000 characters)."
      });
    }

    console.log("\n------------------------------");
    console.log("CHAT REQUEST RECEIVED:", message);

    const risk = analyseRisk(message);

    console.log("RISK:", risk.level, risk.score);

    let aiAnalysis = null;
    let sources = [];
    let olostepError = null;
    let geminiError = null;
    let creditsConsumed = null;
    let reply;
    let aiProvider = "fallback";

    // Olostep research only for suspicious messages
    if (risk.level !== "LOW") {
      try {
        console.log("Starting Olostep research...");

        const research = await getOlostepAnalysis(message);

        aiAnalysis = research.result;
        sources = research.sources;
        creditsConsumed = research.creditsConsumed;

        console.log("Olostep research completed.");

      } catch (error) {
        console.error("Olostep error:", error.message);

        olostepError = error.message;
      }
    }

    // Gemini conversation
    try {
      reply = await getGeminiReply(
        message,
        risk,
        aiAnalysis
      );

      aiProvider = "gemini";

    } catch (error) {
      console.error("GEMINI ERROR:", error.message);

      geminiError = error.message;
      reply = getFallbackReply(risk);
    }

    console.log("AI PROVIDER:", aiProvider);
    console.log("------------------------------\n");

    return res.json({
      success: true,
      reply,
      riskScore: risk.score,
      riskLevel: risk.level,
      warning: risk.warning,
      aiAnalysis,
      sources,
      olostepError,
      geminiError,
      aiProvider,
      creditsConsumed
    });

  } catch (error) {
    console.error("SERVER ERROR:", error.message);

    return res.status(500).json({
      success: false,
      error: "Something went wrong."
    });
  }
});

// -----------------------------
// Server health check
// -----------------------------

app.get("/", (req, res) => {
  res.send("NeuroNex ScamShield AI Server is running!");
});

app.listen(PORT, "0.0.0.0", () => {
  console.log("--------------------------------");
  console.log("ScamShield server running on port", PORT);
  console.log("Gemini model:", GEMINI_MODEL);
  console.log("Gemini API key configured:", !!process.env.GEMINI_API_KEY);
  console.log("Olostep API key configured:", !!process.env.OLOSTEP_API_KEY);
  console.log("--------------------------------");
});
