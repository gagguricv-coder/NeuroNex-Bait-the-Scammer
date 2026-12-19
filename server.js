
require("dotenv").config();

const express = require("express");
const cors = require("cors");

const app = express();

app.use(cors());
app.use(express.json({ limit: "10kb" }));

const PORT = 3000;
const GEMINI_MODEL = process.env.GEMINI_MODEL || "gemini-3.8-flash";
const GEMINI_TIMEOUT_MS = 12000;
const OLOSTEP_TIMEOUT_MS = 90000;

let geminiClient = null;

// ------------------------------------
// Gemini client
// ------------------------------------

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

// ------------------------------------
// Risk detection
// ------------------------------------

function analyseRisk(message) {
  const text = message.toLowerCase();

  const highRiskWords = [
    "otp",
    "upi pin",
    "password",
    "cvv",
    "bank details",
    "share your otp",
    "share me otp",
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

  const hasBankTransactionDetails =
    (text.includes("received: rs") || text.includes("balance: rs")) &&
    /(bit\.ly|tinyurl\.com|t\.co|is\.gd|cutt\.ly)/i.test(text);

  const suspiciousLoanOffer =
    (text.includes("loan available") || text.includes("emi tenure")) &&
    /https?:\/\/|www\./i.test(text);

  if (
    hasBankTransactionDetails ||
    suspiciousLoanOffer ||
    highRiskWords.some(word => text.includes(word))
  ) {
    return {
      score: 85,
      level: "HIGH",
      warning:
        "Danger! Suspicious banking, payment or sensitive information indicators detected."
    };
  }

  if (
    mediumRiskWords.some(word => text.includes(word)) ||
    /https?:\/\/|www\./i.test(text)
  ) {
    return {
      score: 50,
      level: "MEDIUM",
      warning:
        "Suspicious message. Verify the sender before responding."
    };
  }

  return {
    score: 5,
    level: "LOW",
    warning: "No obvious scam indicators detected."
  };
}

// ------------------------------------
// Fast replies for demo messages
// ------------------------------------

function getFastReply(message) {
  const msg = message.toLowerCase().trim();

  // Banking SMS with suspicious short link
  if (
    (msg.includes("received: rs") || msg.includes("balance: rs")) &&
    /(bit\.ly|tinyurl\.com|t\.co|is\.gd|cutt\.ly)/i.test(msg)
  ) {
    return {
      reply:
        "Warning! This SMS contains a suspicious banking link. Don't click it. Verify transactions through your official bank app.",
      score: 85,
      level: "HIGH"
    };
  }

  // Suspicious loan offer
  if (
    (msg.includes("loan available") || msg.includes("emi tenure")) &&
    /https?:\/\/|www\./i.test(msg)
  ) {
    return {
      reply:
        "Warning! This loan offer may be fraudulent. Avoid unknown links and never share your personal or banking details.",
      score: 85,
      level: "HIGH"
    };
  }

  // Normal introduction
  if (/hello my name is/i.test(msg)) {
    return {
      reply: "Hello! Nice to meet you. How can I help you today?",
      score: 5,
      level: "LOW"
    };
  }

  // Asking AI name
  if (/what is your name/i.test(msg)) {
    return {
      reply:
        "I'm ScamShield AI, your scam detection assistant. I help identify suspicious messages.",
      score: 5,
      level: "LOW"
    };
  }

  // Normal conversation
  if (/what are you doing/i.test(msg)) {
    return {
      reply:
        "I'm here to help you detect scam messages and keep you safe online!",
      score: 5,
      level: "LOW"
    };
  }

  return null;
}

// ------------------------------------
// Conversation history
// ------------------------------------

function validateHistory(history) {
  if (!Array.isArray(history)) {
    return [];
  }

  return history
    .filter(item =>
      item &&
      ["user", "assistant"].includes(item.role) &&
      typeof item.text === "string" &&
      item.text.trim().length > 0
    )
    .slice(-12)
    .map(item => ({
      role: item.role === "assistant" ? "model" : "user",
      parts: [
        {
          text: item.text.trim().slice(0, 2000)
        }
      ]
    }));
}

// ------------------------------------
// Gemini AI conversation
// ------------------------------------

async function getGeminiReply(message, risk, history = []) {
  console.log("Connecting to Gemini...");

  const ai = await getGeminiClient();

  const systemInstruction = `
You are NeuroNex ScamShield, a friendly AI assistant.

Your responsibilities:
- Answer normal questions naturally and helpfully.
- Explain online scams in simple language.
- Help users identify possible fraud.
- Give practical safety advice.
- Remember and use the supplied conversation history.
- Keep responses concise and useful.
- Never request OTP, passwords, UPI PIN, CVV or bank details.
- Never claim an unverified message is a confirmed scam.

Current risk:
Level: ${risk.level}
Score: ${risk.score}/100
Warning: ${risk.warning}

For suspicious messages, explain warning signs and safety steps.
For ordinary questions, answer normally.
`;

  const contents = [
    ...history,
    {
      role: "user",
      parts: [{ text: message }]
    }
  ];

  const response = await ai.models.generateContent({
    model: GEMINI_MODEL,
    contents,
    config: {
      systemInstruction,
      temperature: 0.5,
      maxOutputTokens: 250
    }
  });

  const reply = response.text?.trim();

  if (!reply) {
    throw new Error("Gemini returned an empty response.");
  }

  console.log("Gemini response generated successfully.");

  return reply;
}

// ------------------------------------
// Gemini timeout protection
// ------------------------------------

async function getGeminiReplyWithTimeout(message, risk, history) {
  let timeoutId;

  try {
    return await Promise.race([
      getGeminiReply(message, risk, history),

      new Promise((_, reject) => {
        timeoutId = setTimeout(() => {
          reject(new Error("Gemini response timeout."));
        }, GEMINI_TIMEOUT_MS);
      })
    ]);
  } finally {
    clearTimeout(timeoutId);
  }
}

// ------------------------------------
// Olostep research
// ------------------------------------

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
      signal: AbortSignal.timeout(OLOSTEP_TIMEOUT_MS)
    }
  );

  const data = await response.json();

  if (!response.ok) {
    throw new Error(`Olostep API error: ${response.status}`);
  }

  return {
    result: data.result,
    sources: data.sources || data.result?.sources || [],
    creditsConsumed: data.credits_consumed ?? null
  };
}

// ------------------------------------
// Background research
// ------------------------------------

function startBackgroundResearch(message) {
  if (!process.env.OLOSTEP_API_KEY) {
    console.log("Olostep key not configured.");
    return;
  }

  getOlostepAnalysis(message)
    .then(() => {
      console.log("Olostep background research completed.");
    })
    .catch(error => {
      console.error("Olostep background error:", error.message);
    });
}

// ------------------------------------
// Fast fallback responses
// ------------------------------------

function getFallbackReply(risk) {
  if (risk.level === "HIGH") {
    return "Warning! This message may be dangerous. Never share your OTP, PIN, password or banking details. Contact your bank through its official number if you are concerned.";
  }

  if (risk.level === "MEDIUM") {
    return "This message looks suspicious. Verify the sender independently and avoid clicking unknown links or sharing personal information.";
  }

  return "I'm temporarily unable to connect to the AI assistant. Please try again shortly.";
}

// ------------------------------------
// Main chat API
// ------------------------------------

app.post("/api/chat", async (req, res) => {
  const startedAt = Date.now();

  try {
    const message =
      typeof req.body?.message === "string"
        ? req.body.message.trim()
        : "";

    if (!message || message.length > 2000) {
      return res.status(400).json({
        success: false,
        error: "Enter a message (maximum 2000 characters)."
      });
    }

    const history = validateHistory(req.body?.history);

    console.log("\n--------------------------------");
    console.log("CHAT REQUEST:", message);
    console.log("HISTORY MESSAGES:", history.length);

    const risk = analyseRisk(message);

    console.log("RISK:", risk.level, risk.score);

    // Check predefined demo replies first.
    // These return immediately without waiting for Gemini.

    const fastReply = getFastReply(message);

    if (fastReply) {
      const responseTime = Date.now() - startedAt;

      console.log("AI PROVIDER: ScamShield Fast Rules");
      console.log("RESPONSE TIME:", responseTime, "ms");
      console.log("--------------------------------\n");

      return res.json({
        success: true,
        reply: fastReply.reply,
        riskScore: fastReply.score,
        riskLevel: fastReply.level,
        warning:
          fastReply.level === "HIGH"
            ? "Suspicious message detected. Verify independently."
            : "No obvious scam indicators detected.",
        aiAnalysis: null,
        sources: [],
        aiProvider: "ScamShield Fast Rules",
        historyMessagesUsed: history.length,
        responseTimeMs: responseTime,
        researchStatus: "not_required"
      });
    }

    // Start Olostep research independently for suspicious messages.

    if (risk.level !== "LOW") {
      startBackgroundResearch(message);
    }

    let reply;
    let aiProvider = "fallback";
    let geminiError = null;

    try {
      reply = await getGeminiReplyWithTimeout(
        message,
        risk,
        history
      );

      aiProvider = "gemini";

    } catch (error) {
      geminiError = error.message;

      console.error("GEMINI ERROR:", error.message);

      reply = getFallbackReply(risk);
    }

    const responseTime = Date.now() - startedAt;

    console.log("AI PROVIDER:", aiProvider);
    console.log("RESPONSE TIME:", responseTime, "ms");
    console.log("--------------------------------\n");

    return res.json({
      success: true,
      reply: reply,
      riskScore: risk.score,
      riskLevel: risk.level,
      warning: risk.warning,
      aiAnalysis: null,
      sources: [],
      olostepError: null,
      geminiError: geminiError,
      aiProvider: aiProvider,
      creditsConsumed: null,
      historyMessagesUsed: history.length,
      responseTimeMs: responseTime,
      researchStatus:
        risk.level === "LOW"
          ? "not_required"
          : "background"
    });

  } catch (error) {
    console.error("SERVER ERROR:", error.message);

    return res.status(500).json({
      success: false,
      error: "Something went wrong."
    });
  }
});

// ------------------------------------
// Health check
// ------------------------------------

app.get("/", (req, res) => {
  res.send("NeuroNex ScamShield AI Server is running!");
});

// ------------------------------------
// Start server
// ------------------------------------

app.listen(PORT, "0.0.0.0", () => {
  console.log("--------------------------------");
  console.log("ScamShield server running on port", PORT);
  console.log("Gemini model:", GEMINI_MODEL);
  console.log("Gemini timeout:", GEMINI_TIMEOUT_MS, "ms");

  console.log(
    "Gemini API key configured:",
    !!process.env.GEMINI_API_KEY
  );

  console.log(
    "Olostep API key configured:",
    !!process.env.OLOSTEP_API_KEY
  );

  console.log("--------------------------------");
});
