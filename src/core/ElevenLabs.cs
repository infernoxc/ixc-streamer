// IXC Core - ElevenLabs voices (optional): the user's own ElevenLabs account and API key, through ElevenLabs' official API.
// The key is stored encrypted in secrets.dat like the Azure key, is never shown again and never written to a log or an error text.
// A failure never silences the chat voice: the Windows voice takes over, and IXC waits before asking ElevenLabs again.
// Copyright (c) 2026 Ishan (InFerNoxC) - MIT License.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;

namespace IXC {
  public static class ElevenLabs {
    const string KeyName = "elevenlabs.key", Model = "eleven_flash_v2_5";   // the fast model; it speaks Hindi and English
    static string Base { get { return Ep.Get("eleven", "https://api.elevenlabs.io"); } }
    public static bool Ready { get { return !string.IsNullOrEmpty(Secrets.Str(KeyName)); } }
    static readonly object L = new object(); static DateTime offUntil = DateTime.MinValue; static string lastError = ""; static bool rejected;
    static List<Dictionary<string, object>> voices;
    static string CatalogFile { get { return Path.Combine(Cfg.DataDir ?? ".", "elevenlabs-voices.json"); } }

    public static Dictionary<string, object> View() {
      lock (L) { var n = voices == null ? 0 : voices.Count;
        var msg = !Ready ? "Not set up" : rejected ? lastError : DateTime.Now < offUntil ? lastError + " - using the Windows voice for now" : n > 0 ? "Ready - " + n + " voices in your account" : "Key saved - press Test to load your voices";
        return J.D("state", !Ready ? "off" : rejected ? "rejected" : DateTime.Now < offUntil ? "paused" : "ready", "message", msg, "keySet", Ready, "voices", n); } }

    public static IEnumerable<Voice> MenuVoices() {
      if (!Ready) return new Voice[0]; List<Dictionary<string, object>> v; lock (L) v = voices;
      if (v == null) return new Voice[0];
      return v.Select(x => new Voice { Key = "el-" + J.Str(x, "id", ""), Label = "ElevenLabs - " + J.Str(x, "name", ""), Name = J.Str(x, "id", ""), Engine = "eleven", Gender = J.Str(x, "gender", ""), Kind = "elevenlabs" }); }
    public static void Load() {
      try { if (!File.Exists(CatalogFile)) return; var arr = J.Get(J.Parse(File.ReadAllText(CatalogFile)), "voices") as ArrayList; if (arr != null) lock (L) voices = arr.Cast<object>().OfType<Dictionary<string, object>>().ToList(); } catch { } }
    static void Reset() { lock (L) { offUntil = DateTime.MinValue; lastError = ""; rejected = false; } }

    public static string Configure(string key, bool remove) {
      if (remove) { Secrets.Set(KeyName, null); lock (L) voices = null; try { File.Delete(CatalogFile); } catch { } Reset(); return null; }
      key = (key ?? "").Trim();
      if (key.Length == 0 && !Ready) return "Paste your API key from elevenlabs.io";
      if (key.Length > 0) { if (!Regex.IsMatch(key, "^[A-Za-z0-9_-]{20,200}$")) return "That doesn't look like an ElevenLabs API key (no spaces)"; Secrets.Set(KeyName, key); }
      Reset();
      return Secrets.SaveError == null ? null : "Could not save the key (" + Secrets.SaveError + ")"; }

    class Fail : Exception { public Fail(string m) : base(m) { } }
    static byte[] Run(string method, string path, string body, TtsItem it) {
      var req = (HttpWebRequest)WebRequest.Create(Base + path); req.Method = method; req.Timeout = 15000; req.ReadWriteTimeout = 15000; req.UserAgent = "IXC";
      req.Headers["xi-api-key"] = Secrets.Str(KeyName); if (it != null) it.Abort = () => { try { req.Abort(); } catch { } };
      try {
        if (body != null) { var b = Encoding.UTF8.GetBytes(body); req.ContentType = "application/json"; req.ContentLength = b.Length; using (var s = req.GetRequestStream()) s.Write(b, 0, b.Length); }
        using (var resp = (HttpWebResponse)req.GetResponse()) using (var ms = new MemoryStream()) { resp.GetResponseStream().CopyTo(ms); return ms.ToArray(); } }
      catch (WebException e) {
        var r = e.Response as HttpWebResponse; int code = 0; string text = "";
        if (r != null) { code = (int)r.StatusCode; try { using (var sr = new StreamReader(r.GetResponseStream())) text = sr.ReadToEnd(); } catch { } r.Close(); }
        if (text.Contains("quota_exceeded")) throw Pause("your ElevenLabs credits for this month are used up", 3600, false);
        if (code == 401 || code == 403) throw Pause("ElevenLabs didn't accept the key (HTTP " + code + ") - check it and its permissions (Text to Speech and Voices), then press Save", 0, true);
        if (code == 429) throw Pause("ElevenLabs asked IXC to slow down", 30, false);
        if (code >= 400 && code < 500) throw new Fail("ElevenLabs couldn't use this voice or text (HTTP " + code + ")");
        throw Pause(code > 0 ? "ElevenLabs error (HTTP " + code + ")" : "ElevenLabs could not be reached", 60, false); }
      finally { if (it != null) it.Abort = null; } }
    static Fail Pause(string why, int seconds, bool key) { lock (L) { lastError = why; rejected = key; if (!key) offUntil = DateTime.Now.AddSeconds(seconds); } Log.Warn("tts", "ElevenLabs: " + why); return new Fail(why); }

    // null = fine, otherwise why the voice list couldn't be read (this also checks the key)
    public static string FetchVoices() {
      if (!Ready) return "ElevenLabs is not set up";
      try {
        var d = J.Parse(Encoding.UTF8.GetString(Run("GET", "/v1/voices", null, null)));
        var list = J.Objs(d, "voices").Where(x => Regex.IsMatch(J.Str(x, "voice_id", ""), "^[A-Za-z0-9]{8,40}$")).Take(100)
          .Select(x => J.D("id", J.Str(x, "voice_id", ""), "name", U.Trunc(J.Str(x, "name", "voice"), 60), "gender", J.Str(x, "labels.gender", "").ToLowerInvariant() == "female" ? "Female" : "Male")).ToList();
        if (list.Count == 0) return "ElevenLabs answered, but your account lists no voices";
        lock (L) { voices = list; offUntil = DateTime.MinValue; lastError = ""; rejected = false; }
        try { File.WriteAllText(CatalogFile, J.Ser(J.D("voices", list))); } catch { }
        return null; }
      catch (Exception e) { return U.Plain(e); } }

    // MP3 audio, or an exception with a plain reason
    public static byte[] Speak(string text, string voiceId, int ratePct, TtsItem it) {
      if (!Ready) throw new Fail("ElevenLabs is not set up (add your key on the Chat voice page)");
      lock (L) { if (rejected) throw new Fail(lastError); if (DateTime.Now < offUntil) throw new Fail(lastError); }
      var speed = Math.Max(0.7, Math.Min(1.2, 1 + ratePct / 100.0));
      var b = Run("POST", "/v1/text-to-speech/" + Uri.EscapeDataString(voiceId) + "?output_format=mp3_44100_128", J.Ser(J.D("text", text, "model_id", Model, "voice_settings", J.D("speed", speed))), it);
      if (b.Length < 200) throw new Fail("ElevenLabs answered without audio");
      return b; }
  }
}
