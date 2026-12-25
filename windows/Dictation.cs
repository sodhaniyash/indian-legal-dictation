// The window people see, and the setup steps behind it. Handy does the
// listening and typing; this chooses its model, language and text rules.
//
//   Dictation.exe              opens the window
//   Dictation.exe /setup       used by the installer: English, then starts Handy
//   Dictation.exe /language hi changes the language without a window (en, en-large, hi, bn, ar)
//   Dictation.exe /remove      used by the uninstaller: takes our files and settings out again
//
// Written for the C# 5 compiler that comes with Windows.
using System;
using System.Collections;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

class Voice
{
    public string Key, Name, Note, Model, File, Language, Url, Sha, ShaAfterPatch, Size;
    public bool Words;   // give the model our legal words as hints
}

static class Dictation
{
    const string Hf = "https://huggingface.co/";
    public static readonly string Here = Path.GetDirectoryName(Assembly.GetEntryAssembly().Location);
    static readonly string Data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "com.pais.handy");
    static readonly string Models = Path.Combine(Data, "models");
    static readonly string Store = Path.Combine(Data, "settings_store.json");
    static readonly UTF8Encoding Utf8 = new UTF8Encoding(false);   // a byte-order mark would break Handy's settings

    const string Qwen = "Qwen3-ASR-1.7B-Q8_0.gguf", Cohere = "cohere-transcribe-2.0-nano-Q8_0.gguf";
    static Voice MakeCohere(string key, string name, string note, string language)
    {
        return new Voice { Key = key, Name = name, Note = note, Model = "handy-computer/cohere-transcribe-2.0-nano-gguf/" + Cohere, File = Cohere, Language = language, Size = "530 MB",
            Url = Hf + "handy-computer/cohere-transcribe-2.0-nano-gguf/resolve/e964315c3683c5c767418452ccce0819f455ac11/" + Cohere,
            Sha = "2afb16bce03e75f2c25aefc3dbc0eaba8734a98a6ddb3bba50147d6b6fcbcd89" };
    }
    static Voice MakeQwen(string key, string name, string note, string language, bool words)
    {
        return new Voice { Key = key, Name = name, Note = note, Model = "handy-computer/Qwen3-ASR-1.7B-gguf/" + Qwen, File = Qwen, Language = language, Size = "2.2 GB", Words = words,
            Url = Hf + "handy-computer/Qwen3-ASR-1.7B-gguf/resolve/92282af1610a2db19d66f2bef1e260f5deca782d/" + Qwen,
            Sha = "9a0d81792dfea2d5f278b8a63deb3ea6e02139ce42c2301f32ea19c4f77526b7" };
    }
    public static readonly Voice[] Voices =
    {
        MakeCohere("en", "English", "Fast on any computer", "en"),
        MakeQwen("en-large", "English, more accurate", "Slow on most office computers", "en", true),
        MakeQwen("hi", "Hindi, or Hindi with English", "Slow on most office computers", "hi", false),
        new Voice { Key = "bn", Name = "Bengali", Note = "Types without punctuation", Model = "bengali-whisper-medium-handy", File = "bengali-whisper-medium-handy.gguf",
            Language = "bn", Size = "830 MB",
            Url = Hf + "omnixima/bengaliai-whisper-medium-gguf/resolve/a14de0c3232eafdbea1180b49aff0de7e63c1d0c/bengali-whisper-medium-Q8_0.gguf",
            Sha = "7b84d080495a6f8821ec284867844b5292afd12eee4e4113a9dc63e877e35918",
            ShaAfterPatch = "1412906e29f23bd490dbeefe0e3e2030ceb02f9260b132a1f426b1cf5c49253a" },
        MakeCohere("ar", "Arabic", "", "ar"),
    };

    [STAThread]
    static int Main(string[] args)
    {
        try { ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072; } catch (NotSupportedException) { }   // TLS 1.2
        if (args.Length == 0)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new Window());
            return 0;
        }
        try
        {
            if (args[0] == "/setup" || args[0] == "/language")
            {
                Voice v = Voices.First(x => x.Key == (args.Length > 1 ? args[1] : "en"));
                if (!Have(v)) Fetch(v, null);
                Use(v);
            }
            else if (args[0] == "/remove") Remove();
            else return 2;
            return 0;
        }
        catch (Exception e)
        {
            Directory.CreateDirectory(Data);
            File.WriteAllText(Path.Combine(Data, "legal-dictation-error.txt"), e.ToString(), Utf8);
            return 1;
        }
    }

    // --- Models -----------------------------------------------------------
    public static bool Have(Voice v)
    {
        if (File.Exists(Path.Combine(Models, v.File))) return true;
        // Handy also uses models it downloaded itself, which are in this shared folder.
        string repo = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), @".cache\huggingface\hub",
            "models--" + v.Model.Replace("/" + v.File, "").Replace("/", "--"), "snapshots");
        return Directory.Exists(repo) && Directory.GetDirectories(repo).Any(d => File.Exists(Path.Combine(d, v.File)));
    }

    // Download, check, and only then put the file in place. progress gets 0 to 100.
    public static void Fetch(Voice v, Action<int> progress)
    {
        Directory.CreateDirectory(Models);
        string part = Path.Combine(Models, v.File + ".partial");
        var request = (HttpWebRequest)WebRequest.Create(v.Url);
        request.UserAgent = "indian-legal-dictation";
        using (var response = request.GetResponse())
        using (var from = response.GetResponseStream())
        using (var to = File.Create(part))
        {
            var buffer = new byte[1 << 20]; long done = 0, total = response.ContentLength; int n, last = -1;
            while ((n = from.Read(buffer, 0, buffer.Length)) > 0)
            {
                to.Write(buffer, 0, n); done += n;
                int percent = total > 0 ? (int)(done * 100 / total) : 0;
                if (progress != null && percent != last) progress(last = percent);
            }
        }
        if (Sha(part) != v.Sha) { File.Delete(part); throw new IOException("The download was damaged. Please try again."); }
        if (v.ShaAfterPatch != null)
        {
            // Handy asks every Whisper model for timestamps. This one was trained
            // without them, and drops the first word when asked. Changing one byte of
            // its header (the "no timestamps" token number, 50363 to 50362) avoids that.
            using (var f = File.OpenWrite(part)) { f.Seek(3002, SeekOrigin.Begin); f.WriteByte(0xBA); }
            if (Sha(part) != v.ShaAfterPatch) { File.Delete(part); throw new IOException("Could not prepare the Bengali model."); }
        }
        File.Move(part, Path.Combine(Models, v.File));
    }

    static string Sha(string path)
    {
        using (var s = SHA256.Create()) using (var f = File.OpenRead(path))
            return string.Concat(s.ComputeHash(f).Select(b => b.ToString("x2")));
    }

    // --- Handy --------------------------------------------------------------
    static string FindHandy()
    {
        string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        return new[] { Path.Combine(local, "Handy"), Path.Combine(local, @"Programs\Handy"),
                       Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Handy") }
            .Select(d => Path.Combine(d, "handy.exe")).FirstOrDefault(File.Exists);
    }

    static void StopHandy()
    {
        foreach (var p in Process.GetProcessesByName("handy"))
            try { p.Kill(); p.WaitForExit(5000); } catch (Win32Exception) { } catch (InvalidOperationException) { }
    }

    public static bool StartHandy()
    {
        if (Process.GetProcessesByName("handy").Length > 0) return true;
        string exe = FindHandy();
        if (exe == null) return false;
        Process.Start(new ProcessStartInfo(exe, "--start-hidden") { UseShellExecute = false, WorkingDirectory = Path.GetDirectoryName(exe) });
        return true;
    }

    // --- Settings: change only what we need and keep everything else ----------
    static string[] OurWords()
    {
        return File.ReadAllLines(Path.Combine(Here, "legal-words.txt"), Utf8).Select(w => w.Trim()).Where(w => w.Length > 0).ToArray();
    }

    static Dictionary<string, object> Load()
    {
        var json = new JavaScriptSerializer { MaxJsonLength = int.MaxValue };
        // Unreadable settings throw here, so they are never overwritten.
        return File.Exists(Store) ? json.Deserialize<Dictionary<string, object>>(File.ReadAllText(Store, Utf8)) : new Dictionary<string, object>();
    }

    static Dictionary<string, object> Settings(Dictionary<string, object> all)
    {
        object s;
        if (!all.TryGetValue("settings", out s) || !(s is Dictionary<string, object>)) all["settings"] = s = new Dictionary<string, object>();
        return (Dictionary<string, object>)s;
    }

    static void Save(Dictionary<string, object> all)
    {
        Directory.CreateDirectory(Data);
        if (File.Exists(Store)) File.Copy(Store, Store + ".backup-" + DateTime.Now.ToString("yyyyMMdd-HHmmss"), true);
        string text = new JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Serialize(all);
        File.WriteAllText(Store + ".new", text, Utf8);
        File.Copy(Store + ".new", Store, true);
        File.Delete(Store + ".new");
    }

    static void SetWords(Dictionary<string, object> s, bool add)
    {
        object had; string[] ours = OurWords();
        var theirs = s.TryGetValue("custom_words", out had) && had is IEnumerable ? ((IEnumerable)had).Cast<object>().Select(o => "" + o).Where(w => !ours.Contains(w)) : new string[0];
        s["custom_words"] = (add ? theirs.Concat(ours) : theirs).ToArray();
    }

    public static void Use(Voice v)
    {
        StopHandy();
        string hooks = Path.Combine(Data, "hooks");
        Directory.CreateDirectory(hooks);
        File.Copy(Path.Combine(Here, "transcription.exe"), Path.Combine(hooks, "transcription"), true);
        File.Copy(Path.Combine(Here, "legal-fixes.txt"), Path.Combine(hooks, "legal-fixes.txt"), true);

        bool isNew = !File.Exists(Store);
        var all = Load(); var s = Settings(all);
        s["selected_model"] = v.Model;
        s["selected_language"] = v.Language;
        s["append_trailing_space"] = true;
        s["onboarding_completed"] = true;
        // Press, speak, press again; or hold for the whole sentence. Handy's own limit
        // between a press and a hold is 300 ms, too short for many people.
        s["shortcut_activation"] = "hold_or_toggle";
        s["hold_threshold_ms"] = 700;
        s["extra_recording_buffer_ms"] = 300;   // the last word was cut off when the second press came early
        // The small model types nothing for silence, so give it everything: Handy's silence
        // filter threw away 44% of one quiet recording. The large ones can invent words.
        bool small = v.File == Cohere;
        s["vad_enabled"] = !small;
        // On Intel graphics the first sentence took 11 s to prepare. The processor needs about 1 s.
        s["transcribe_accelerator"] = small ? "cpu" : "auto";
        // Only for models that take the words as hints. For the others Handy swaps in
        // similar-sounding words itself, which turned "after the expiry" into "after the ex parte".
        SetWords(s, v.Words);
        if (isNew) { s["autostart_enabled"] = true; s["start_hidden"] = true; }   // respect existing choices
        Save(all);
        StartHandy();
    }

    static void Remove()
    {
        StopHandy();
        foreach (string f in new[] { "transcription", "legal-fixes.txt", "last_dictation.txt" })
        {
            string p = Path.Combine(Data, "hooks", f);
            if (File.Exists(p)) File.Delete(p);
        }
        if (File.Exists(Store)) { var all = Load(); SetWords(Settings(all), false); Save(all); }
    }

    public static Voice Current()
    {
        try
        {
            var s = Settings(Load()); object m, l;
            s.TryGetValue("selected_model", out m); s.TryGetValue("selected_language", out l);
            return Voices.FirstOrDefault(v => v.Model == m as string && v.Language == l as string);
        }
        catch (ArgumentException) { return null; }
    }
}

class Window : Form
{
    readonly Label status = new Label { AutoSize = false, Height = 26, Dock = DockStyle.Fill, ForeColor = Color.FromArgb(0, 100, 60) };
    readonly ProgressBar bar = new ProgressBar { Dock = DockStyle.Fill, Visible = false };
    readonly ComboBox voices = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 460, Font = new Font("Segoe UI", 12), Margin = new Padding(3, 3, 3, 8) };
    readonly TextBox practice = new TextBox { Multiline = true, Dock = DockStyle.Fill, Font = new Font("Segoe UI", 13), ScrollBars = ScrollBars.Vertical, AcceptsReturn = true };
    bool ready;

    static Label Para(string s, float size, FontStyle style, Color color)
    {
        return new Label { Text = s, AutoSize = true, MaximumSize = new Size(640, 0), Font = new Font("Segoe UI", size, style), ForeColor = color, Margin = new Padding(3, 3, 3, 6) };
    }

    public Window()
    {
        Text = "Indian Legal Dictation 0.3.1";
        Font = new Font("Segoe UI", 11);
        BackColor = Color.White;
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(700, 680);
        MinimumSize = new Size(640, 600);
        StartPosition = FormStartPosition.CenterScreen;
        try { Icon = Icon.ExtractAssociatedIcon(Assembly.GetEntryAssembly().Location); } catch (Exception) { }

        Color dark = Color.FromArgb(30, 30, 30), grey = Color.FromArgb(90, 90, 90);
        var page = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(24, 18, 24, 14), ColumnCount = 1 };
        page.Controls.Add(Para("Press  Ctrl + Space.  Speak.  Press it again.", 20, FontStyle.Bold, dark));
        page.Controls.Add(Para("Your words are typed after the second press, wherever the cursor is: Word, Gmail, WhatsApp, anywhere. Esc cancels. You can close this window and dictation keeps working.", 11, FontStyle.Regular, grey));
        page.Controls.Add(Para("Practise here", 12, FontStyle.Bold, dark));
        page.Controls.Add(practice);
        page.Controls.Add(Para("You can also say", 12, FontStyle.Bold, dark));
        page.Controls.Add(Para("“new paragraph”    “full stop”    “comma”    “open bracket … close bracket”\n“scratch that” to remove the last sentence\n“correct plaintiff to petitioner” to fix a word in what you just dictated", 11, FontStyle.Regular, grey));
        page.Controls.Add(Para("I will speak", 12, FontStyle.Bold, dark));
        page.Controls.Add(voices);
        page.Controls.Add(status);
        page.Controls.Add(bar);
        page.Controls.Add(Para("Always check section numbers, names and dates before you file. Your voice stays on this computer.", 10, FontStyle.Regular, grey));
        var help = new LinkLabel { Text = "Nothing is typed, or words are wrong? Click here", AutoSize = true, Margin = new Padding(3, 6, 3, 3) };
        help.LinkClicked += delegate { Help(); };
        page.Controls.Add(help);
        for (int i = 0; i < page.Controls.Count; i++)
            page.RowStyles.Add(page.Controls[i] == practice ? new RowStyle(SizeType.Percent, 100) : new RowStyle(SizeType.AutoSize));
        Controls.Add(page);

        foreach (Voice v in Dictation.Voices) voices.Items.Add(v.Name + (v.Note == "" ? "" : "  (" + v.Note.ToLowerInvariant() + ")"));
        Voice now = Dictation.Current();
        voices.SelectedIndex = now == null ? -1 : Array.IndexOf(Dictation.Voices, now);
        voices.SelectedIndexChanged += delegate { if (ready) Change(Dictation.Voices[voices.SelectedIndex]); };
        Shown += delegate
        {
            practice.Focus();
            bool on = Dictation.StartHandy();
            Say(on ? "Dictation is on." : "Dictation is not installed. Please run the installer again.", on);
            ready = true;
        };
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if (bar.Visible && e.CloseReason == CloseReason.UserClosing && MessageBox.Show(this, "The download has not finished. Stop it and close?",
                "Download", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) e.Cancel = true;
        base.OnFormClosing(e);
    }

    void Say(string s, bool good) { status.Text = s; status.ForeColor = good ? Color.FromArgb(0, 100, 60) : Color.FromArgb(170, 30, 30); }

    void Change(Voice v)
    {
        if (!Dictation.Have(v) && MessageBox.Show(this, v.Name + " needs a one-time download of " + v.Size + ". Download it now?",
                "Download", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) { Reselect(); return; }
        voices.Enabled = false; bar.Value = 0; bar.Visible = !Dictation.Have(v);
        Say(bar.Visible ? "Downloading. You can keep working." : "Changing…", true);
        var work = new BackgroundWorker { WorkerReportsProgress = true };
        work.DoWork += delegate { if (!Dictation.Have(v)) Dictation.Fetch(v, work.ReportProgress); Dictation.Use(v); };
        work.ProgressChanged += (o, e) => bar.Value = Math.Min(100, e.ProgressPercentage);
        work.RunWorkerCompleted += (o, e) =>
        {
            voices.Enabled = true; bar.Visible = false;
            if (e.Error == null) Say("Ready for " + v.Name + ".", true);
            else { Say("That did not work: " + e.Error.Message, false); Reselect(); }
        };
        work.RunWorkerAsync();
    }

    void Reselect()
    {
        ready = false;
        Voice now = Dictation.Current();
        voices.SelectedIndex = now == null ? -1 : Array.IndexOf(Dictation.Voices, now);
        ready = true;
    }

    void Help()
    {
        Dictation.StartHandy();
        MessageBox.Show(this, "1. Check that a microphone is plugged in. If words come out wrong, set its volume to 100 in Settings, System, Sound, Input.\n\n2. In the Windows page that opens next, switch on “Let desktop apps access your microphone”.\n\n" +
            "3. Click where you want the text, press Ctrl + Space, speak, then press Ctrl + Space again. Do not press Esc, because it cancels. The first sentence takes longer than the rest.", "Help with dictation");
        try { Process.Start("ms-settings:privacy-microphone"); } catch (Win32Exception) { }
    }
}
