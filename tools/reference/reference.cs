// Runs stories with inkle's own runtime and writes down everything they say: the file that GMInk's self-test must match line by line.
//   reference make <folder with .ink files> <folder with .ink files> ... <out.txt>
//   reference check <file written by GMInk>     runs the same commands again with the states that GMInk saved
//   reference json <story.ink> <out.ink.json>   compiles one story
//   reference pack <folder> <out.txt>           compiles the .ink files of a folder into one file
// See README.md in this folder for building it. Lines that start with = are commands, the lines after them are what came of it.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using Ink.Runtime;
using Path = System.IO.Path;

class Files : Ink.IFileHandler {
    public string Root;
    public string ResolveInkFilename(string name) { return Path.GetFullPath(Path.Combine(Root, name)); }
    public string LoadInkFileContents(string full) { return File.ReadAllText(full); }
}

class Run {
    public Story S; public List<string> Log = new List<string>(); string json; bool ahead;
    public static string Esc(string t) { return t.Replace("\\", "\\\\").Replace("\n", "\\n").Replace("\r", "\\r"); }
    static string Text(object v) { return v == null ? "none" : Esc(v.ToString()); }
    public Run(string j) { json = j; }

    public static List<string> Externals(string json) {
        var r = new List<string>();
        foreach (System.Text.RegularExpressions.Match m in System.Text.RegularExpressions.Regex.Matches(json, "\"x\\(\\)\":\"([^\"]+)\""))
            if (!r.Contains(m.Groups[1].Value)) r.Add(m.Groups[1].Value);
        return r;
    }

    void Start(int seed, bool aheadSafe) {
        S = new Story(json); ahead = aheadSafe;
        S.onError += (m, t) => Log.Add((t == Ink.ErrorType.Warning ? "W " : "E ") + Esc(m));
        S.allowExternalFunctionFallbacks = true;
        foreach (var name in Externals(json)) {
            if (S.mainContentContainer.namedContent.ContainsKey(name)) continue;
            var n = name;
            S.BindExternalFunctionGeneral(n, args => {
                Log.Add("F " + n + "(" + string.Join(",", args.Select(Text).ToArray()) + ")");
                if (args.Length > 0 && args[0] is string) return "<" + args[0] + ">";
                return args.Length;
            }, ahead);
        }
        S.state.storySeed = seed; S.state.previousRandom = 0;
        foreach (string v in S.variablesState) S.ObserveVariable(v, (name, value) => Log.Add("O " + name + " " + Text(value)));
    }

    public void Do(string line) {
        string c = line.Substring(0, 2), a = line.Length > 3 ? line.Substring(3) : "";
        if (c == "=W") { var p = a.Split(' '); Start(int.Parse(p[0]), p[1] == "1"); }
        else if (c == "=C") {
            string t = S.Continue(); Log.Add("T " + Esc(t));
            foreach (var g in S.currentTags) Log.Add("# " + Esc(g));
        }
        else if (c == "=M") Log.Add("T " + Esc(S.ContinueMaximally()));
        else if (c == "=?") {
            Log.Add("? " + (S.canContinue ? "more" : "stop"));
            foreach (var x in S.currentChoices) { Log.Add("? " + x.index + " " + Esc(x.text)); if (x.tags != null) foreach (var g in x.tags) Log.Add("? # " + Esc(g)); }
        }
        else if (c == "=P") S.ChooseChoiceIndex(int.Parse(a));
        else if (c == "=G") { var p = a.Split(' '); S.ChoosePathString(p[0], true, p.Skip(1).Select(x => (object)int.Parse(x)).ToArray()); }
        else if (c == "=F") { string t; object r = S.EvaluateFunction(a, out t); Log.Add("R " + Text(r)); Log.Add("T " + Esc(t)); }
        else if (c == "=L") S.SwitchFlow(a);
        else if (c == "=D") S.SwitchToDefaultFlow();
        else if (c == "=V") {
            foreach (string v in S.variablesState) Log.Add("V " + v + " " + Text(S.variablesState[v]));
            Log.Add("V turn " + S.state.currentTurnIndex);
            foreach (var k in S.mainContentContainer.namedContent.Keys) { int n = S.state.VisitCountAtPathString(k); if (n > 0) Log.Add("V at " + k + " " + n); }
        }
        else if (c == "=S") S.state.LoadJson(a);
        else throw new Exception("what is " + line);
    }
}

static class Program {
    static uint rnd;
    static int Pick(int n) { rnd = rnd * 1103515245u + 12345u; return (int)((rnd >> 16) % (uint)n); }
    static int crashes = 0, lines = 0, walks = 0;

    // one walk; stops before a command that makes inkle's runtime crash
    static List<string> Walk(string json, int w, string go, Action<Run, List<string>> extra) {
        var r = new Run(json); var o = new List<string>(); bool dead = false; rnd = (uint)(w * 7919 + 1);
        Func<string, bool> step = line => {
            if (dead) return false;
            r.Log.Clear();
            try { r.Do(line); } catch (Exception e) {
                if (e is StoryException && !line.StartsWith("=W")) { o.Add(line); foreach (var l in r.Log) o.Add(l); o.Add("X"); return true; }
                crashes++; Console.WriteLine("  stops: " + line + "  " + e.GetType().Name + " " + e.Message); dead = true; return false;
            }
            o.Add(line); o.AddRange(r.Log); return true;
        };
        if (!step("=W " + (w * 37 + 11) + " " + (w % 2))) return o;
        if (go != "") step(go);
        for (int t = 0; t < 30 && !dead; t++) {
            int n = 0;
            while (!dead && r.S.canContinue && n++ < 120) step("=C");
            step("=?"); if (dead) break;
            if (w % 3 == t % 3 && !dead) {
                bool hidden = System.Text.RegularExpressions.Regex.IsMatch(json, "\"flg\":(8|9|12|13|24|25|28|29)\\b") && r.S.state.generatedChoices.Any(c => c.isInvisibleDefault);
                if (!hidden) { string j = r.S.state.ToJson(); step("=S " + j); step("=?"); }
            }
            if (r.S.canContinue) break;
            if (r.S.currentChoices.Count == 0) break;
            step("=P " + Pick(r.S.currentChoices.Count));
        }
        step("=V");
        return o;
    }

    static string Compile(string file, List<string> messages) {
        var h = new Files { Root = Path.GetDirectoryName(Path.GetFullPath(file)) };
        string src = File.ReadAllText(file);
        var opt = new Ink.Compiler.Options { sourceFilename = null, fileHandler = h, countAllVisits = src.Contains("COUNT ALL VISITS"), errorHandler = (m, t) => messages.Add(t + ": " + m) };
        Story s = null;
        try { s = new Ink.Compiler(src, opt).Compile(); } catch (Exception e) { messages.Add(e.GetType().Name + ": " + e.Message); }
        return s == null || messages.Any(m => m.StartsWith("Error")) ? null : s.ToJson();
    }

    static void Make(string[] a) {
        var w = new StringBuilder(); int stories = 0;
        for (int d = 1; d < a.Length - 1; d++) {
            foreach (string f in Directory.GetFiles(a[d], "*.ink", SearchOption.AllDirectories).OrderBy(x => x, StringComparer.Ordinal)) {
                if (f.Contains("includes") ) continue;
                string name = (Path.GetFileName(Path.GetDirectoryName(f)) + "/" + Path.GetFileNameWithoutExtension(f)).ToLowerInvariant();
                var msg = new List<string>(); string j = Compile(f, msg);
                if (j == null) { Console.WriteLine(name + ": not a story: " + (msg.Count > 0 ? msg[0] : "")); continue; }
                Console.WriteLine(name); stories++;
                w.Append("@ " + name + "\n" + j + "\n");
                var seen = new HashSet<string>();
                var all = new List<List<string>>();
                for (int k = 0; k < 6; k++) all.Add(Walk(j, k, "", null));
                var knots = new Story(j).mainContentContainer.namedContent;
                int nk = 0;
                foreach (var kv in knots) {
                    if (kv.Key == "global decl" || !(kv.Value is Container)) continue;
                    var box = (Container)kv.Value; int args = 0;
                    while (args < box.content.Count && box.content[args] is VariableAssignment) args++;
                    if (nk++ >= 500) break;
                    string dump = j; bool func = IsFunction(box);
                    if (func && args == 0) { all.Add(Walk(j, 0, "=F " + kv.Key, null)); }
                    else if (!func) all.Add(Walk(j, 1, "=G " + kv.Key + string.Concat(Enumerable.Range(1, args).Select(i => " " + i).ToArray()), null));
                }
                foreach (var o in all) {
                    if (o.Count == 0) continue;
                    string body = string.Join("\n", o.Skip(1).Where(x => !x.StartsWith("=S")).ToArray());
                    if (!seen.Add(body)) continue;
                    walks++; lines += o.Count;
                    foreach (var l in o) w.Append(l + "\n");
                }
            }
        }
        File.WriteAllText(a[a.Length - 1], w.ToString(), new UTF8Encoding(false));
        Console.WriteLine(stories + " stories, " + walks + " walks, " + lines + " lines, stopped before " + crashes + " crashes of inkle's runtime");
    }

    static bool IsFunction(Container c) {
        foreach (var o in c.content) {
            var cc = o as ControlCommand; if (cc != null && cc.commandType == ControlCommand.CommandType.PopFunction) return true;
            var k = o as Container; if (k != null && IsFunction(k)) return true;
        }
        foreach (var kv in c.namedContent) { var k = kv.Value as Container; if (k != null && !c.content.Contains(k) && IsFunction(k)) return true; }
        return false;
    }

    static int Check(string file) {
        Run r = null; string name = "", json = null; int at = 0, good = 0, bad = 0, n = 0; bool skip = false;
        foreach (string line in File.ReadAllLines(file)) {
            n++;
            if (line.StartsWith("@ ")) { name = line.Substring(2); json = null; continue; }
            if (json == null) { json = line; r = new Run(json); r.Log = new List<string>(); at = 0; continue; }
            if (line.StartsWith("=")) {
                if (line.StartsWith("=W")) skip = false;
                if (skip) continue;
                if (at < r.Log.Count) { bad++; Console.WriteLine(name + " line " + n + ": more came: " + r.Log[at]); }
                r.Log.Clear(); at = 0;
                try { r.Do(line); } catch (StoryException) { r.Log.Add("X"); } catch (Exception e) { bad++; skip = true; Console.WriteLine(name + " line " + n + ": " + e.GetType().Name + " " + e.Message); }
            } else if (!skip) {
                string got = at < r.Log.Count ? r.Log[at] : "(nothing)"; at++;
                if (got == line) good++; else { bad++; if (bad < 60) Console.WriteLine(name + " line " + n + ":\n   file   " + line + "\n   inkle  " + got); }
            }
        }
        Console.WriteLine("checked with inkle's runtime: " + good + " lines the same, " + bad + " not");
        return bad == 0 ? 0 : 1;
    }

    static int Main(string[] a) {
        CultureInfo.DefaultThreadCurrentCulture = CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;
        if (a.Length >= 3 && a[0] == "make") { Make(a); return 0; }
        if (a.Length == 2 && a[0] == "check") return Check(a[1]);
        if (a.Length == 3 && a[0] == "pack") {
            var o = new StringBuilder();
            foreach (string f in Directory.GetFiles(a[1], "*.ink").OrderBy(x => x, StringComparer.Ordinal)) {
                var m = new List<string>(); string j = Compile(f, m); foreach (var x in m) Console.WriteLine(Path.GetFileName(f) + " " + x);
                if (j != null) o.Append("@ " + Path.GetFileNameWithoutExtension(f) + "\n" + j + "\n");
            }
            File.WriteAllText(a[2], o.ToString(), new UTF8Encoding(false)); return 0;
        }
        if (a.Length == 3 && a[0] == "json") { var m = new List<string>(); string j = Compile(a[1], m); foreach (var x in m) Console.WriteLine(x); if (j == null) return 1; File.WriteAllText(a[2], j, new UTF8Encoding(false)); return 0; }
        Console.WriteLine("make | check | json | pack"); return 2;
    }
}
