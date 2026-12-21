// TYPE UP! Neural speech endpoint. Azure credentials stay server-side.
const VOICES = new Set([
  "de-AT-IngridNeural",
  "de-AT-JonasNeural",
  "de-DE-ConradNeural",
  "de-DE-KatjaNeural"
]);
function xmlEscape(value) {
  return String(value).replace(/[&<>"']/g, c => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&apos;"
  }[c]));
}
module.exports = async function handler(req, res) {
  if (req.method !== "POST") {
    res.setHeader("Allow", "POST");
    return res.status(405).json({ error: "Nur POST ist erlaubt." });
  }
  const key = process.env.AZURE_SPEECH_KEY;
  const region = process.env.AZURE_SPEECH_REGION;
  if (!key || !region) {
    return res.status(503).json({
      error: "Die natürliche KI-Stimme ist noch nicht eingerichtet. Azure Speech F0 muss zuerst verbunden werden."
    });
  }
  const body = req.body || {};
  const text = typeof body.text === "string" ? body.text.trim() : "";
  const voice = VOICES.has(body.voice) ? body.voice : "de-AT-IngridNeural";
  const rateMap = { slow: "-12%", medium: "-4%", normal: "0%" };
  const rate = rateMap[body.rate] || "-4%";
  if (!text || text.length > 3000) {
    return res.status(400).json({ error: "Der Text muss zwischen 1 und 3000 Zeichen lang sein." });
  }
  const ssml = `<speak version="1.0" xml:lang="${voice.startsWith("de-AT") ? "de-AT" : "de-DE"}"><voice name="${voice}"><prosody rate="${rate}" volume="medium">${xmlEscape(text)}</prosody></voice></speak>`;
  try {
    const response = await fetch(`https://${region}.tts.speech.microsoft.com/cognitiveservices/v1`, {
      method: "POST",
      headers: {
        "Ocp-Apim-Subscription-Key": key,
        "Content-Type": "application/ssml+xml",
        "X-Microsoft-OutputFormat": "audio-24khz-48kbitrate-mono-mp3"
      },
      body: ssml
    });
    if (!response.ok) {
      const detail = await response.text().catch(() => "");
      console.error("Azure Speech error", response.status, detail.slice(0, 500));
      return res.status(502).json({ error: "Azure Speech konnte die Stimme gerade nicht erzeugen. Prüfe Region und F0-Ressource." });
    }
    const audio = Buffer.from(await response.arrayBuffer());
    res.setHeader("Content-Type", "audio/mpeg");
    res.setHeader("Cache-Control", "no-store");
    res.setHeader("Content-Length", String(audio.length));
    return res.status(200).send(audio);
  } catch (error) {
    console.error("TYPE UP speech request failed", error);
    return res.status(502).json({ error: "Die Sprachausgabe ist momentan nicht erreichbar." });
  }
};
