// Voice-command layer for Handy on Windows. A port of mac/transcription, checked
// by the same tests; see that file for the list of commands. Rule-based only:
// every word it has no rule for is left as transcribed.
//
// Handy runs "hooks\transcription", with no extension, so the program is
// installed under that name. It is built as a windowed program so that no black
// window flashes up. Written for the C# 5 compiler that comes with Windows.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

static class Hook
{
    const RegexOptions I = RegexOptions.IgnoreCase | RegexOptions.CultureInvariant;
    static readonly UTF8Encoding Utf8 = new UTF8Encoding(false);
    static readonly string Dir = Path.GetDirectoryName(Assembly.GetEntryAssembly().Location);
    static readonly string State = Path.Combine(Dir, "last_dictation.txt");

    static int Main()
    {
        string t;
        using (var r = new StreamReader(Console.OpenStandardInput(), Utf8)) t = r.ReadToEnd();
        byte[] b = Utf8.GetBytes(Run(t.TrimEnd()));
        using (var o = Console.OpenStandardOutput()) o.Write(b, 0, b.Length);
        return 0;
    }

    static string Sub(string s, string pattern, string with, RegexOptions o = RegexOptions.CultureInvariant)
    { return Regex.Replace(s, pattern, with, o); }
    static string Sub(string s, string pattern, MatchEvaluator with, RegexOptions o = RegexOptions.CultureInvariant)
    { return Regex.Replace(s, pattern, with, o); }
    static bool Same(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
    static string Cap(string s) { return s.Length == 0 ? s : char.ToUpperInvariant(s[0]) + s.Substring(1); }

    // --- The last dictation, kept so that "correct X to Y" has something to work on.
    static void SaveLast(string s) { try { File.WriteAllText(State, s, Utf8); } catch (IOException) { } catch (UnauthorizedAccessException) { } }
    static string ReadLast() { try { return File.ReadAllText(State, Utf8); } catch (IOException) { return ""; } catch (UnauthorizedAccessException) { return ""; } }

    [DllImport("user32.dll")]
    static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
    static void KeystrokeUndo()
    {
        if (!string.IsNullOrEmpty(Environment.GetEnvironmentVariable("HANDY_HOOK_TEST"))) return;
        const byte ctrl = 0x11, z = 0x5A; const uint up = 2;
        keybd_event(ctrl, 0, 0, UIntPtr.Zero); keybd_event(z, 0, 0, UIntPtr.Zero);
        keybd_event(z, 0, up, UIntPtr.Zero); keybd_event(ctrl, 0, up, UIntPtr.Zero);
        Thread.Sleep(150);
    }

    // --- Known mishearings, from legal-fixes.txt next to this program.
    static string Fixes(string t)
    {
        string file = Path.Combine(Dir, "legal-fixes.txt");
        if (!File.Exists(file)) return t;
        foreach (string line in File.ReadAllLines(file, Utf8))
        {
            if (line.Trim().Length == 0 || line.TrimStart().StartsWith("#", StringComparison.Ordinal)) continue;
            int at = line.IndexOf("=>", StringComparison.Ordinal);
            if (at < 0) continue;
            string from = line.Substring(0, at).Trim(), to = line.Substring(at + 2).Trim();
            if (from.Length == 0) continue;
            // "*" stands for any letters within one word.
            string find = "(" + string.Join(@"[\w'-]*", from.Split('*').Select(Regex.Escape)) + @")(?![\w'-])";
            // A pattern with "*" can also match the correct phrase: leave that as it is.
            bool any = from.Contains("*");
            // Keep the capital letter if the phrase starts a sentence.
            t = Sub(t, @"(^|[.!?]\s+)" + find, m => m.Groups[1].Value + (Same(m.Groups[2].Value, to) ? m.Groups[2].Value : Cap(to)), I);
            t = Sub(t, @"(?<![\w'-])" + find, m => any && Same(m.Value, to) ? m.Value : to, I);
        }
        return t;
    }

    // --- Numbers in citations: "Section one thirty eight" => "Section 138".
    static readonly string[] Ones = ("zero one two three four five six seven eight nine ten eleven twelve " +
        "thirteen fourteen fifteen sixteen seventeen eighteen nineteen").Split(' ');
    static readonly string[] TensWords = "twenty thirty forty fifty sixty seventy eighty ninety".Split(' ');
    static readonly Dictionary<string, int> Num = new Dictionary<string, int>();
    static string digit, number;

    static void BuildNumbers()
    {
        for (int i = 1; i < 20; i++) Num[Ones[i]] = i;
        for (int i = 0; i < TensWords.Length; i++)
        {
            Num[TensWords[i]] = (i + 2) * 10;
            for (int j = 1; j < 10; j++) Num[TensWords[i] + " " + Ones[j]] = (i + 2) * 10 + j;
        }
        var longest = Num.Keys.OrderByDescending(k => k.Length).ToList();
        string two = string.Join("|", longest.Select(k => k.Replace(" ", "[ -]")));
        string big = string.Join("|", longest.Where(k => Num[k] > 9).Select(k => k.Replace(" ", "[ -]")));
        digit = string.Join("|", Ones.Skip(1).Take(9));
        number = "(?:(?:" + digit + ")(?:[ -](?:" + digit + "|zero|oh)){2}|(?:" + digit + ")[ -]hundred(?:[ -](?:and[ -])?(?:" + two + "))?|(?:" +
            digit + ")[ -](?:" + big + ")|" + two + @"|[0-9]{1,3}[A-Z]{0,2})(?![\w-])";
    }

    static string Value(string spoken)
    {
        string w = spoken.ToLowerInvariant().Replace('-', ' ').Replace(" and ", " ");
        if (w[0] >= '0' && w[0] <= '9') return w.ToUpperInvariant();
        if (Num.ContainsKey(w)) return Num[w].ToString();
        string[] p = w.Split(' ');
        if (p.Length == 3 && p.All(x => x == "zero" || x == "oh" || (Num.ContainsKey(x) && Num[x] < 10)))   // one zero three
            return string.Concat(p.Select(x => Num.ContainsKey(x) ? Num[x].ToString() : "0"));
        string rest = string.Join(" ", p.Skip(p.Length > 1 && p[1] == "hundred" ? 2 : 1));
        return (Num[p[0]] * 100 + (rest == "" ? 0 : Num[rest])).ToString();
    }

    static string Roman(int v)
    {
        var r = new StringBuilder();
        int[] n = { 50, 40, 10, 9, 5, 4, 1 }; string[] s = { "L", "XL", "X", "IX", "V", "IV", "I" };
        for (int i = 0; i < n.Length; i++) while (v >= n[i]) { r.Append(s[i]); v -= n[i]; }
        return r.ToString();
    }

    static string Citations(string t)
    {
        BuildNumbers();
        // "Article to twenty seven" is a mishearing of "two twenty seven".
        t = Sub(t, @"\b(Section|Article)\s+to\s+(?=(?:" + string.Join("|", TensWords) + ")[ -](?:" + digit + @")\b)", "$1 two ");
        t = Sub(t, @"\border\s+(" + number + @"|[ivxl]+),?\s+(?=rules?\s+" + number + ")", m =>
        {
            string o = m.Groups[1].Value, v = Regex.IsMatch(o, "^[ivxl]+$", I) ? o.ToUpperInvariant() : Value(o);
            int n;
            return "Order " + (int.TryParse(v, out n) && n >= 1 && n <= 51 ? Roman(n) : v) + " ";
        }, I);
        return Sub(t, @"\b(sections?|articles?|(?<=[IVXL] )rules?)\s+(" + number + @")((?:(?:,|\s+and|\s+or|\s+to|,\s+and)\s+" + number + ")*)", m =>
            Cap(m.Groups[1].Value.ToLowerInvariant()) + " " + Value(m.Groups[2].Value) + Sub(m.Groups[3].Value, number, x => Value(x.Value), I), I);
    }

    static string Run(string t)
    {
        t = Citations(Fixes(t));

        // --- Commands said on their own.
        string bare = Sub(Sub(t.ToLowerInvariant(), @"[\p{P}$+<=>^`|~]+", ""), @"\s+", " ").Trim();
        if (Regex.IsMatch(bare, @"^(?:delete that|scratch that|undo|undo that)\z")) { KeystrokeUndo(); SaveLast(""); return ""; }
        Match c = Regex.Match(t, @"^\s*(?:correct|change|replace)\s+(.+?)\s+(?:to|with|into)\s+(.+?)[.!?]?\s*$", I);
        if (c.Success)
        {
            string last = ReadLast(), to = c.Groups[2].Value;
            var find = new Regex(@"(?<!\w)" + Regex.Escape(c.Groups[1].Value) + @"(?!\w)", I);   // whole words: "5" must not match in "15"
            if (find.IsMatch(last))
            {
                last = find.Replace(last, m => to, 1);
                KeystrokeUndo(); SaveLast(last); return last;
            }
            // Nothing to correct: fall through and type the words as spoken.
        }

        // --- Commands inside a dictation.
        // "scratch that" removes the sentence or clause just before it.
        var scratch = new Regex(@"[,.]?\s*\bscratch that\b[,.]?\s*", I);
        for (Match m = scratch.Match(t); m.Success; m = scratch.Match(t))
        {
            string pre = Sub(t.Substring(0, m.Index), @"(?:^|(?<=[.!?]))\s*[^.!?]*\z", ""), post = t.Substring(m.Index + m.Length);
            t = pre + (pre != "" && post != "" ? " " : "") + post;
        }
        string[,] punct = {
            { "exclamation mark", "!" }, { "question mark", "?" }, { "close bracket", ")" }, { "open bracket", " (" },
            { "close quote", "\"" }, { "semi colon", ";" }, { "open quote", " \"" }, { "full stop", "." },
            { "semicolon", ";" }, { "colon", ":" }, { "comma", "," } };
        for (int i = 0; i < punct.GetLength(0); i++)
        {
            string v = punct[i, 1], say = @"[,.]?\s*\b" + punct[i, 0] + @"\b[,.]?";
            if (".?!".Contains(v)) t = Sub(t, say + @"(\s*)(\w?)", m => v + m.Groups[1].Value + m.Groups[2].Value.ToUpperInvariant(), I);
            else t = Sub(t, say, m => v, I);
        }
        t = Sub(t, @"\s*\bnew paragraph\b[,.]?\s*", "\n\n", I);
        t = Sub(t, @"\s*\bnew line\b[,.]?\s*", "\n", I);
        // Capitalise after new lines; tidy spaces.
        t = Sub(t, @"(\n)(\p{Ll})", m => "\n" + m.Groups[2].Value.ToUpperInvariant());
        t = Sub(t, @"^(\p{Ll})", m => m.Value.ToUpperInvariant());
        t = Sub(t, @"[ \t]+([.,;:?!)])", "$1"); t = Sub(t, @"\( ", "("); t = Sub(t, @"[ \t]{2,}", " ");
        t = Sub(t, "^ +", "", RegexOptions.Multiline);
        SaveLast(t);
        return t;
    }
}
