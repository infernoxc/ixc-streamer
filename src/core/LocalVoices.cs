// IXC Core - free voice apps that run on the streamer's own PC: Voicebox (github.com/jamiepine/voicebox) and VoiceStudio
// (github.com/debpalash/VoiceStudio). IXC talks to the local speech service each one offers (/v1/audio/voices and /v1/audio/speech):
// no key, no account, and the text never leaves this PC. The app has to be open. If it isn't, the Windows voice takes over.
// Copyright (c) 2026 Ishan (InFerNoxC) - MIT License.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace IXC {
  public class LocalVoiceApp {
    public string Id, Name, Prefix, Default, Page;
    public List<Dictionary<string, object>> Voices; public bool Running; public string Error = ""; public DateTime CheckedAt = DateTime.MinValue; public int Busy;
  }

  public static class LocalVoices {
    public const int TimeoutMs = 60000;   // the first message after the app starts also loads the voice model
    public static readonly LocalVoiceApp[] Apps = {
      new LocalVoiceApp { Id = "voicebox", Name = "Voicebox", Prefix = "vb-", Default = "http://127.0.0.1:17493", Page = "https://github.com/jamiepine/voicebox/releases/latest" },
      new LocalVoiceApp { Id = "voicestudio", Name = "VoiceStudio", Prefix = "vs-", Default = "http://127.0.0.1:3900", Page = "https://github.com/debpalash/VoiceStudio/releases/latest" } };
    static readonly object L = new object();
    static LocalVoiceApp Find(string id) { return Apps.FirstOrDefault(a => a.Id == id); }
    public static bool Is(string engine) { return Find(engine) != null; }

    static string Base(LocalVoiceApp a) {
      var u = (Settings.Str("tts." + a.Id + ".url") ?? "").Trim().TrimEnd('/');
      if (!Regex.IsMatch(u, "^https?://[A-Za-z0-9.\\-]+(:\\d{1,5})?$")) u = a.Default;
      return Ep.Get(a.Id, u); }
    static string CatalogFile(LocalVoiceApp a) { return Path.Combine(Cfg.DataDir ?? ".", a.Id + "-voices.json"); }
    // the last voice list is kept, so a chosen voice is still there after a restart even while the app is closed
    public static void Load() {
      foreach (var a in Apps) try { if (!File.Exists(CatalogFile(a))) continue; var arr = J.Get(J.Parse(File.ReadAllText(CatalogFile(a))), "voices") as ArrayList; if (arr != null) lock (L) a.Voices = arr.Cast<object>().OfType<Dictionary<string, object>>().ToList(); } catch { } }

    public static IEnumerable<Voice> MenuVoices() {
      var r = new List<Voice>();
      lock (L) foreach (var a in Apps) if (a.Voices != null) foreach (var x in a.Voices)
        r.Add(new Voice { Key = a.Prefix + J.Str(x, "id", ""), Label = a.Name + " - " + J.Str(x, "name", ""), Name = J.Str(x, "id", ""), Engine = a.Id, Gender = J.Str(x, "gender", ""), Kind = "app" });
      return r; }

    public static List<object> View() {
      lock (L) return Apps.Select(a => { int n = a.Voices == null ? 0 : a.Voices.Count;
        var msg = a.Running ? "Open on this PC - " + n + (n == 1 ? " voice" : " voices") : a.CheckedAt == DateTime.MinValue ? "Not checked yet" : a.Error.Length > 0 ? a.Error : "Not open";
        return (object)J.D("id", a.Id, "name", a.Name, "running", a.Running, "voices", n, "message", msg, "page", a.Page); }).ToList(); }

    class Fail : Exception { public Fail(string m) : base(m) { } }
    static byte[] Run(LocalVoiceApp a, string method, string path, string body, int timeout, TtsItem it) {
      var req = (HttpWebRequest)WebRequest.Create(Base(a) + path); req.Method = method; req.Timeout = timeout; req.ReadWriteTimeout = timeout; req.UserAgent = "IXC"; req.Proxy = null;
      if (it != null) it.Abort = () => { try { req.Abort(); } catch { } };
      try {
        if (body != null) { var b = Encoding.UTF8.GetBytes(body); req.ContentType = "application/json"; req.ContentLength = b.Length; using (var s = req.GetRequestStream()) s.Write(b, 0, b.Length); }
        using (var resp = (HttpWebResponse)req.GetResponse()) using (var ms = new MemoryStream()) { resp.GetResponseStream().CopyTo(ms); return ms.ToArray(); } }
      catch (WebException e) {
        var r = e.Response as HttpWebResponse;
        if (r != null) { int code = (int)r.StatusCode; string text = ""; try { using (var sr = new StreamReader(r.GetResponseStream())) text = sr.ReadToEnd(); } catch { } r.Close();
          Dictionary<string, object> d; var why = ""; if (J.TryParse(text, out d)) { why = J.Str(d, "error.message", ""); if (why.Length == 0) why = J.Str(d, "detail", ""); }
          throw new Fail(a.Name + ": " + (why.Length > 0 ? U.Trunc(why, 220) : "error (HTTP " + code + ")")); }
        if (e.Status == WebExceptionStatus.Timeout) throw new Fail(a.Name + " did not answer within " + timeout / 1000 + " s");
        throw new Fail(a.Name + " isn't open on this PC - start it and try again"); }
      catch (IOException) { throw new Fail(a.Name + " stopped answering"); }
      finally { if (it != null) it.Abort = null; } }

    // reads the app's voice list. null = fine, otherwise why not
    public static string Refresh(string id) {
      var a = Find(id); if (a == null) return "unknown voice app";
      string err = null; List<Dictionary<string, object>> list = null;
      try {
        var d = J.Parse(Encoding.UTF8.GetString(Run(a, "GET", "/v1/audio/voices", null, 8000, null)));
        var rows = J.Objs(d, "data").Concat(J.Objs(d, "voices"));   // Voicebox says "data", VoiceStudio "voices"
        list = rows.Where(x => J.Str(x, "type", "") != "openai_alias" && Regex.IsMatch(J.Str(x, "id", ""), "^[A-Za-z0-9_.:-]{1,56}$"))
          .Select(x => J.D("id", J.Str(x, "id", ""), "name", U.Trunc(J.Str(x, "name", J.Str(x, "id", "")), 50) + (J.Str(x, "language", "").Length > 0 ? " (" + U.Trunc(J.Str(x, "language", ""), 8) + ")" : ""),
            "gender", J.Str(x, "gender", "").ToLowerInvariant().StartsWith("f") ? "Female" : "Male")).Take(200).ToList();
        if (a.Id == "voicestudio") list.Insert(0, J.D("id", "default", "name", "its default voice", "gender", "Female"));
        if (list.Count == 0) err = a.Name + " is open, but has no voices yet - add one inside " + a.Name; }
      catch (Fail e) { err = e.Message; }
      catch (Exception) { err = "Something else answered at " + Base(a) + " - is that " + a.Name + "?"; list = null; }
      bool changed = false;
      lock (L) {
        a.CheckedAt = DateTime.Now; a.Running = list != null; a.Error = err ?? "";
        if (list != null && (a.Voices == null || J.Ser(list) != J.Ser(a.Voices))) { a.Voices = list; changed = true; try { File.WriteAllText(CatalogFile(a), J.Ser(J.D("voices", list))); } catch { } } }
      if (changed) Tts.AnnounceVoices();
      return err; }
    // looks for the apps in the background (at most once a minute), so their voices appear without pressing anything
    public static void MaybeRefresh() {
      foreach (var app in Apps) { var a = app;
        if ((DateTime.Now - a.CheckedAt).TotalSeconds < 60 || Interlocked.Exchange(ref a.Busy, 1) == 1) continue;
        Task.Run(() => { try { Refresh(a.Id); } catch (Exception e) { Log.Debug("tts", a.Name + ": " + U.Plain(e)); } finally { Interlocked.Exchange(ref a.Busy, 0); } }); } }

    // WAV audio, or an exception with a plain reason
    public static byte[] Speak(string engine, string voiceId, string text, int ratePct, TtsItem it) {
      var a = Find(engine); var speed = Math.Max(0.5, Math.Min(2.0, 1 + ratePct / 100.0));
      try {
        var b = Run(a, "POST", "/v1/audio/speech", J.Ser(J.D("model", "tts-1", "input", text, "voice", voiceId, "response_format", "wav", "speed", speed)), TimeoutMs, it);
        if (b.Length < 200) throw new Fail(a.Name + " answered without audio");
        lock (L) { a.Running = true; a.Error = ""; a.CheckedAt = DateTime.Now; }
        return b; }
      catch (Fail e) { lock (L) { a.Error = e.Message; } if (it == null || !it.Cancelled) Log.Warn("tts", e.Message); throw; } }
  }
}
