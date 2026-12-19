
const { onRequest } = require("firebase-functions/v2/https");

exports.analyzeScam = onRequest(
  { maxInstances: 2 },
  async (req, res) => {
    res.set("Access-Control-Allow-Origin", "*");
    res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
    res.set("Access-Control-Allow-Headers", "Content-Type");

    if (req.method === "OPTIONS") {
      return res.status(204).send("");
    }

    if (req.method !== "POST") {
      return res.status(405).json({
        error: "POST method required"
      });
    }

    try {
      const message = req.body?.message?.trim();

      if (!message || message.length > 2000) {
        return res.status(400).json({
          error: "Message is required (max 2000 characters)"
        });
      }

      const apiKey = process.env.OLOSTEP_API_KEY;

      if (!apiKey) {
        return res.status(500).json({
          error: "Olostep API key not configured"
        });
      }

      const response = await fetch(
        "https://api.olostep.com/v1/answers",
        {
          method: "POST",
          headers: {
            "Authorization": `Bearer ${apiKey}`,
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            task: `Research this suspicious message and assess scam risk.
                   Message: ${message}
                   Explain warning signs and provide supporting sources.
                   Do not assume it is a scam without evidence.`
          }),
          signal: AbortSignal.timeout(90000)
        }
      );

      const data = await response.json();

      if (!response.ok) {
        console.error("Olostep API error:", response.status);
        return res.status(502).json({
          error: "Olostep request failed"
        });
      }

      return res.status(200).json({
        success: true,
        result: data.result,
        credits_consumed: data.credits_consumed
      });

    } catch (error) {
      console.error("Analysis error:", error.message);

      return res.status(500).json({
        error: "Scam analysis failed"
      });
    }
  }
);
