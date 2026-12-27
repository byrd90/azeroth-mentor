// AM Updater: keeps Azeroth Mentor (WoW Forever) up to date.
// It asks am.byrd90.com for the newest version, downloads it, checks it, and installs it: at once when WoW is closed, and
// while you play when the update only changes files the game already knows (then /reload in WoW starts it).
// It works only while its window is open. It does not start with Windows, does not use the registry, does not replace itself and starts no other program.
// It touches only the AzerothMentor5 add-on folders and its own folder.
// Reports: only if you pressed Allow in the game (Mentor > Error log > Report). The add-on writes the report into its own saved file; this program reads that one file and sends the report, nothing else.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("AM Updater")]
[assembly: AssemblyProduct("AM Updater")]
[assembly: AssemblyCompany("byrd90")]
[assembly: AssemblyCopyright("Copyright 2026 byrd90. GPL-3.0")]
[assembly: AssemblyDescription("Keeps the Azeroth Mentor add-on up to date. Source: github.com/byrd90/azeroth-mentor")]
[assembly: AssemblyVersion("1.5.0.0")]

static class Core
{
#if TEST
    public static string Feed = Environment.GetEnvironmentVariable("AM_FEED"), ReportUrl = Environment.GetEnvironmentVariable("AM_REPORT");
#else
    public const string Feed = "https://am.byrd90.com/updates/", ReportUrl = "https://am.byrd90.com/api/report";
#endif
    public const string Main = "AzerothMentor5";
    static readonly Regex Folder = new Regex(@"^AzerothMentor5(_[A-Za-z]+)*$");
    static readonly Regex Kind = new Regex(@"\.(lua|toc|xml|txt|md|tga|blp|ttf)$", RegexOptions.IgnoreCase);
    public static readonly string Home = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "AMUpdater");
    static string Saved { get { return Path.Combine(Home, "folder.txt"); } }

    // ---- where WoW Forever is ----
    public static string AddOns()
    {
        try { if (File.Exists(Saved)) { string s = File.ReadAllText(Saved).Trim(); if (Directory.Exists(s)) return s; } } catch { }
        List<string> roots = new List<string>();
        try
        {
            foreach (DriveInfo d in DriveInfo.GetDrives())
                if (d.DriveType == DriveType.Fixed)
                    foreach (string s in new[] { "Program Files (x86)", "Program Files", "Games", "" }) roots.Add(Path.Combine(d.Name, s, "World of Warcraft"));
        }
        catch { }
        foreach (string r in roots) { string a = FromAny(r); if (a != null) { Remember(a); return a; } }
        return null;
    }
    // accepts the World of Warcraft folder, _forever_, Interface or AddOns
    public static string FromAny(string p)
    {
        if (string.IsNullOrEmpty(p)) return null;
        foreach (string f in new[] { Path.Combine(p, "_forever_"), p, Path.GetDirectoryName(p), Path.GetDirectoryName(Path.GetDirectoryName(p) ?? "x") })
            try { if (!string.IsNullOrEmpty(f) && Path.GetFileName(f) == "_forever_" && Directory.Exists(f)) { string a = Path.Combine(f, "Interface", "AddOns"); Directory.CreateDirectory(a); return a; } } catch { }
        return null;
    }
    public static void Remember(string a) { try { Directory.CreateDirectory(Home); File.WriteAllText(Saved, a); } catch { } }

    // ---- versions ----
    public static Version Installed(string addons) { return TocVersion(Path.Combine(addons, Main)); }
    static Version TocVersion(string dir)
    {
        try { foreach (string l in File.ReadAllLines(Path.Combine(dir, Main + ".toc"))) { Match m = Regex.Match(l, @"^##\s*Version:\s*([\d.]+)"); if (m.Success) return new Version(m.Groups[1].Value); } } catch { }
        return null;
    }
    public class Update { public Version Ver, App; public string File, Hash; }
    public static Version Mine { get { return Short(Assembly.GetExecutingAssembly().GetName().Version); } }
    static Version Short(Version v) { return new Version(v.Major, v.Minor, Math.Max(v.Build, 0)); }
    static string Url(string f) { return Feed + f; }
    static WebClient Web() { WebClient w = new WebClient(); w.Headers["User-Agent"] = "AMUpdater/1.5"; w.CachePolicy = new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore); return w; }
    // ---- reports: one at a time, each one once ----
    static readonly Regex Waiting = new Regex("\"AM5OUT1:([0-9a-f]{6,12}-[0-9a-f]{6}):([A-Za-z0-9+/]{16,40000}={0,2})\""), Yes = new Regex(@"\[""share""\] = \{[^{}]*\[""ok""\] = true");
    static readonly Dictionary<string, DateTime> seen = new Dictionary<string, DateTime>(); static DateTime notBefore = DateTime.MinValue;
    static string SentFile { get { return Path.Combine(Home, "sent.txt"); } }
    public static bool SendReport(string addons)      // true = one report was sent
    {
        if (DateTime.UtcNow < notBefore) return false;
        string acc = Path.Combine(Path.GetDirectoryName(Path.GetDirectoryName(addons)), "WTF", "Account"); if (!Directory.Exists(acc)) return false;
        List<string> sent = new List<string>(); try { if (File.Exists(SentFile)) sent.AddRange(File.ReadAllLines(SentFile)); } catch { }
        foreach (string a in Directory.GetDirectories(acc))
        {
            string f = Path.Combine(a, "SavedVariables", Main + ".lua"); if (!File.Exists(f)) continue;
            DateTime at = File.GetLastWriteTimeUtc(f), was; if (seen.TryGetValue(f, out was) && was == at) continue;
            string t; using (FileStream s = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (StreamReader q = new StreamReader(s)) t = q.ReadToEnd();
            if (Yes.IsMatch(t))
                foreach (Match m in Waiting.Matches(t))
                {
                    string id = m.Groups[1].Value, key = id + " " + m.Groups[2].Value.Length; if (sent.Contains(key)) continue;      // a session that went on after a reload has a longer report: that one goes too
                    byte[] body; try { body = Convert.FromBase64String(m.Groups[2].Value); } catch { continue; }
                    int code = Post(body);
                    if (code != 200 && code != 400 && code != 413) { notBefore = DateTime.UtcNow.AddMinutes(code == 429 ? 1 : 30); return false; }      // busy or not reachable: later
                    sent.Add(key); while (sent.Count > 300) sent.RemoveAt(0); Directory.CreateDirectory(Home); File.WriteAllLines(SentFile, sent.ToArray());
                    return code == 200;
                }
            seen[f] = at;
        }
        return false;
    }
    static int Post(byte[] body)
    {
        try { using (WebClient w = Web()) { w.Headers["Content-Type"] = "text/plain; charset=utf-8"; w.UploadData(ReportUrl, "POST", body); return 200; } }
        catch (WebException e) { HttpWebResponse r = e.Response as HttpWebResponse; return r == null ? 0 : (int)r.StatusCode; }
    }
    public static Update Latest()      // latest.txt: version, file name, SHA-256, one per line; then (optional) the newest AM Updater, only to say so in the window
    {
        string t; using (WebClient w = Web()) t = w.DownloadString(Url("latest.txt"));
        string[] l = t.Replace("\r", "").Split(new[] { '\n' });
        if (l.Length < 3 || !Regex.IsMatch(l[0], @"^\d+(\.\d+){1,3}$") || !Regex.IsMatch(l[1], @"^[A-Za-z0-9_.-]+\.zip$") || !Regex.IsMatch(l[2], "^[0-9a-fA-F]{64}$")) throw new Exception("The update list could not be read.");
        Update u = new Update { Ver = new Version(l[0]), File = l[1], Hash = l[2].ToLowerInvariant() };
        if (l.Length > 3 && Regex.IsMatch(l[3], @"^\d+\.\d+\.\d+$")) u.App = new Version(l[3]);
        return u;
    }
    static string Hash(string f) { using (SHA256 h = SHA256.Create()) using (FileStream s = File.OpenRead(f)) return BitConverter.ToString(h.ComputeHash(s)).Replace("-", "").ToLowerInvariant(); }
    public static string Download(Update u)
    {
        Directory.CreateDirectory(Home); string f = Path.Combine(Home, "update.zip");
        if (File.Exists(f) && Hash(f) == u.Hash) return f;
        string part = f + ".part"; using (WebClient w = Web()) w.DownloadFile(Url(u.File), part);
        if (Hash(part) != u.Hash) { File.Delete(part); throw new Exception("The download was damaged. It will be tried again."); }
        if (File.Exists(f)) File.Delete(f); File.Move(part, f); return f;
    }

#if TEST
    public static int Check()      // the build runs this on Windows: 77 = everything an update needs works
    {
        try
        {
            Update u = Latest(); if (u.Ver == null) return 1;
            string t = Path.Combine(Path.GetTempPath(), "AMUpdater_check_" + Process.GetCurrentProcess().Id); Directory.CreateDirectory(t);
            try
            {
                string z = Path.Combine(t, "a.zip"); byte[] toc = System.Text.Encoding.UTF8.GetBytes("## Version: " + u.Ver + "\n");
                using (FileStream s = File.Create(z)) using (ZipArchive a = new ZipArchive(s, ZipArchiveMode.Create)) using (Stream e = a.CreateEntry(Main + "/" + Main + ".toc").Open()) e.Write(toc, 0, toc.Length);
                string addons = Path.Combine(t, "_forever_", "Interface", "AddOns"); Directory.CreateDirectory(addons);
                Install(z, u, addons); if (!u.Ver.Equals(Installed(addons)) || !InstallLive(z, u, addons)) return 2;
                SendReport(addons); GameOpen(addons);
            }
            finally { try { Directory.Delete(t, true); } catch { } }
            return 77;
        }
        catch { return 3; }
    }
#endif

    // ---- is this WoW running? ----
    public static bool GameOpen(string addons)
    {
        string game = Path.GetDirectoryName(Path.GetDirectoryName(addons));
        foreach (Process p in Process.GetProcessesByName("Wow"))
            using (p) try { if (p.MainModule.FileName.StartsWith(game, StringComparison.OrdinalIgnoreCase)) return true; } catch { return true; }      // cannot tell: wait
        return false;
    }

    // ---- install: unpack beside AddOns, then swap whole folders; anything going wrong puts the old ones back ----
    static string Tmp(string addons) { return Path.Combine(Path.GetDirectoryName(addons), "AMUpdater_tmp"); }
    static List<string> Unpack(string zip, Update u, string fresh)
    {
        Directory.CreateDirectory(fresh); List<string> folders = new List<string>(); long total = 0;
        using (ZipArchive z = ZipFile.OpenRead(zip))
            foreach (ZipArchiveEntry e in z.Entries)
            {
                string n = e.FullName.Replace('\\', '/'); if (n.EndsWith("/")) continue;
                string[] p = n.Split(new[] { '/' }); bool bad = p.Length < 2 || !Folder.IsMatch(p[0]) || !Kind.IsMatch(n) || n.IndexOf(':') >= 0;
                foreach (string s in p) if (s == ".." || s == "." || s == "") bad = true;
                total += e.Length; if (bad || total > 300000000) throw new Exception("The update holds something that does not belong in it: " + n);
                string to = Path.Combine(fresh, Path.Combine(p)); Directory.CreateDirectory(Path.GetDirectoryName(to)); e.ExtractToFile(to, true);
                if (!folders.Contains(p[0])) folders.Add(p[0]);
            }
        if (!u.Ver.Equals(TocVersion(Path.Combine(fresh, Main)))) throw new Exception("The update is not the version it says it is.");
        return folders;
    }
    public static void Install(string zip, Update u, string addons)
    {
        string tmp = Tmp(addons), fresh = Path.Combine(tmp, "new"), old = Path.Combine(tmp, "old");
        Recover(addons); Directory.CreateDirectory(old); List<string> folders = Unpack(zip, u, fresh);
        List<string> done = new List<string>();
        try
        {
            foreach (string f in folders)
            {
                string at = Path.Combine(addons, f), keep = Path.Combine(old, f);
                if (Directory.Exists(at)) Directory.Move(at, keep);
                done.Add(f); Directory.Move(Path.Combine(fresh, f), at);
            }
        }
        catch { Recover(addons, done); throw; }
        Directory.Move(old, Path.Combine(tmp, "done"));      // from here on the new version stays, whatever happens
        Directory.Delete(tmp, true);
    }
    // ---- while WoW runs: only when the update has exactly the files the game already knows. Changed files are written one by one; false = wait until WoW is closed ----
    public static bool InstallLive(string zip, Update u, string addons)
    {
        string tmp = Tmp(addons), fresh = Path.Combine(tmp, "new"), live = Path.Combine(tmp, "live"), mark = Path.Combine(tmp, "live.txt");
        if (Directory.Exists(Path.Combine(tmp, "old"))) return false;
        Recover(addons); List<string> folders = Unpack(zip, u, fresh), changed = new List<string>(), done = new List<string>(); bool same = true;
        foreach (string f in folders)
        {
            if (!Directory.Exists(Path.Combine(addons, f))) { same = false; break; }
            List<string> a = Files(fresh, f), b = Files(addons, f); if (a.Count != b.Count) { same = false; break; }
            foreach (string r in a) if (!File.Exists(Path.Combine(addons, r))) same = false; else if (Hash(Path.Combine(fresh, r)) != Hash(Path.Combine(addons, r))) changed.Add(r);
        }
        if (!same) { Directory.Delete(tmp, true); return false; }
        string toc = Path.Combine(Main, Main + ".toc"); if (changed.Remove(toc)) changed.Add(toc);      // the version line goes last
        foreach (string r in changed) { string k = Path.Combine(live, r); Directory.CreateDirectory(Path.GetDirectoryName(k)); File.Copy(Path.Combine(addons, r), k, true); }
        File.WriteAllText(mark, "keep");      // from here on Recover puts the kept files back
        try { foreach (string r in changed) { done.Add(r); File.Copy(Path.Combine(fresh, r), Path.Combine(addons, r), true); } }
        catch (Exception e)
        {
            foreach (string r in done) try { File.Copy(Path.Combine(live, r), Path.Combine(addons, r), true); } catch { if (r != done[done.Count - 1]) throw; }      // the last one is the file that could not be written
            File.Delete(mark); Directory.Delete(tmp, true); if (e is IOException || e is UnauthorizedAccessException) return false; throw;
        }
        File.Delete(mark); Directory.Delete(tmp, true); return true;
    }
    static List<string> Files(string root, string folder)
    {
        List<string> l = new List<string>(); foreach (string f in Directory.GetFiles(Path.Combine(root, folder), "*", SearchOption.AllDirectories)) l.Add(f.Substring(root.TrimEnd('\\', '/').Length + 1)); return l;
    }
    // also run at the start: finishes the way back if the PC went off in the middle of an install
    public static void Recover(string addons, List<string> added = null)
    {
        string tmp = Path.Combine(Path.GetDirectoryName(addons), "AMUpdater_tmp"), old = Path.Combine(tmp, "old"); if (!Directory.Exists(tmp)) return;
        string live = Path.Combine(tmp, "live"), mark = Path.Combine(tmp, "live.txt");
        if (File.Exists(mark)) { foreach (string f in Directory.GetFiles(live, "*", SearchOption.AllDirectories)) File.Copy(f, Path.Combine(addons, f.Substring(live.Length + 1)), true); File.Delete(mark); }
        if (added != null) foreach (string f in added) { string at = Path.Combine(addons, f); if (Directory.Exists(at)) Directory.Delete(at, true); }
        if (Directory.Exists(old)) foreach (string d in Directory.GetDirectories(old)) { string at = Path.Combine(addons, Path.GetFileName(d)); if (Directory.Exists(at)) Directory.Delete(at, true); Directory.Move(d, at); }
        Directory.Delete(tmp, true);
    }
}

class Win : Form
{
    readonly Label line = new Label(), sub = new Label(); readonly Button go = new Button(), pick = new Button(), away = new Button();
    readonly NotifyIcon tray = new NotifyIcon(); readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
    bool busy; DateTime nextLook = DateTime.MinValue; Core.Update ready; string zip; Version wait;

    public Win()
    {
        Text = "AM Updater " + Core.Mine.ToString(2); ClientSize = new Size(360, 132); FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(34, 34, 42); ForeColor = Color.FromArgb(225, 225, 232); Font = new Font("Segoe UI", 9f);
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { Icon = SystemIcons.Application; }
        line.SetBounds(14, 12, 332, 22); line.Font = new Font("Segoe UI", 11f); sub.SetBounds(14, 38, 332, 34); sub.ForeColor = Color.FromArgb(150, 150, 164);
        Dress(go, "Check now", 14, delegate { nextLook = DateTime.MinValue; Tick(); }); Dress(pick, "WoW folder", 118, delegate { Choose(); });
        Dress(away, "Uninstall", 222, delegate { Uninstall(); });
        Controls.AddRange(new Control[] { line, sub, go, pick, away });
        tray.Icon = Icon; tray.Text = "AM Updater"; tray.Visible = true; tray.MouseClick += delegate { Open(); };      // for the short notes while you play; closing the window ends the program
        FormClosed += delegate { tray.Visible = false; };
        timer.Interval = 30000; timer.Tick += delegate { Tick(); }; timer.Start(); Shown += delegate { Tick(); };
    }
    void Dress(Button b, string t, int x, EventHandler f) { b.Text = t; b.SetBounds(x, 90, 96, 27); b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderColor = Color.FromArgb(80, 80, 96); b.BackColor = Color.FromArgb(52, 52, 64); b.Click += f; }
    public void Open() { WindowState = FormWindowState.Normal; Activate(); }
    void Say(string a, string b) { line.Text = a; sub.Text = b; string t = "AM Updater: " + a; tray.Text = t.Length > 63 ? t.Substring(0, 63) : t; }

    void Choose()
    {
        using (FolderBrowserDialog d = new FolderBrowserDialog { Description = "Pick your World of Warcraft folder", ShowNewFolderButton = false })
            if (d.ShowDialog(this) == DialogResult.OK) { string a = Core.FromAny(d.SelectedPath); if (a == null) MessageBox.Show(this, "WoW Forever (_forever_) is not in that folder.", "AM Updater"); else { Core.Remember(a); nextLook = DateTime.MinValue; Tick(); } }
    }

    // every 30 seconds: install what is waiting if it can be; once an hour: look for a new version
    void Tick()
    {
        if (busy) return; busy = true; bool look = DateTime.UtcNow >= nextLook; if (look) nextLook = DateTime.UtcNow.AddHours(1);
        if (look && ready == null) Say("Checking...", "");
        ThreadPool.QueueUserWorkItem(delegate
        {
            string a = null, b = null, pop = null;
            try
            {
                string dir = Core.AddOns();
                if (dir == null) { a = "WoW Forever not found"; b = "Press WoW folder and pick your World of Warcraft folder."; }
                else
                {
                    bool open = Core.GameOpen(dir); if (!open) Core.Recover(dir);
                    Version have = Core.Installed(dir);
                    if (look) { Core.Update u = Core.Latest(); if (have == null || u.Ver > have) { zip = Core.Download(u); ready = u; } else { ready = null; a = "Up to date: " + have; b = u.App != null && u.App > Core.Mine ? "AM Updater " + u.App.ToString(2) + " is out: am.byrd90.com/beta" : "Checked " + DateTime.Now.ToShortTimeString() + ". Looks every hour while this is open."; } }
                    try { if (!look && Core.SendReport(dir)) { a = "Report sent"; b = "Thank you. It helps fix Mentor."; } } catch { }
                    if (ready != null)
                    {
                        if (have != null && have >= ready.Ver) { ready = null; a = "Up to date: " + have; b = ""; }
                        else if (open && !ready.Ver.Equals(wait) && Core.InstallLive(zip, ready, dir)) { a = "Updated to " + ready.Ver; b = "Type /reload in WoW to use it."; pop = "Azeroth Mentor " + ready.Ver + " is installed. Type /reload in WoW to use it."; ready = null; try { File.Delete(zip); } catch { } }
                        else if (open) { bool first = !ready.Ver.Equals(wait); wait = ready.Ver; a = ready.Ver + " is ready"; b = "It has new files, so it installs when you close WoW."; if (first) pop = "Azeroth Mentor " + ready.Ver + " is ready. It installs when you close WoW."; }
                        else { Core.Install(zip, ready, dir); a = "Updated to " + ready.Ver; b = have == null ? "Azeroth Mentor is installed." : "It was " + have + "."; pop = "Azeroth Mentor is now " + ready.Ver + "."; ready = null; try { File.Delete(zip); } catch { } }
                    }
                }
            }
            catch (UnauthorizedAccessException) { a = "Windows blocked the install"; b = "Close WoW and the Curse app. It tries again in 10 minutes."; nextLook = DateTime.UtcNow.AddMinutes(10); ready = null; }
            catch (WebException) { a = "Could not reach the update page"; b = "It tries again in 10 minutes."; nextLook = DateTime.UtcNow.AddMinutes(10); }
            catch (Exception e) { a = "Could not update"; b = e.Message; nextLook = DateTime.UtcNow.AddMinutes(10); ready = null; }
            try { BeginInvoke((MethodInvoker)delegate { busy = false; if (a != null) Say(a, b); if (pop != null) tray.ShowBalloonTip(4000, "AM Updater", pop, ToolTipIcon.None); }); } catch { busy = false; }
        });
    }

    void Uninstall()      // the few small files this program keeps; the add-on stays
    {
        if (MessageBox.Show(this, "Remove what AM Updater keeps on this PC?\n\nAzeroth Mentor and its settings stay.", "AM Updater", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
        timer.Stop(); foreach (string n in new[] { "folder.txt", "sent.txt", "update.zip", "update.zip.part" }) try { File.Delete(Path.Combine(Core.Home, n)); } catch { }
        try { Directory.Delete(Core.Home); } catch { }      // only if nothing else is in it
        MessageBox.Show(this, "Done. Now delete the AMUpdater.exe you downloaded." + (Directory.Exists(Core.Home) ? "\n\nAn older version left files here, you can delete this folder too:\n" + Core.Home : ""), "AM Updater"); Close();
    }
}

static class Program
{
    [STAThread]
    static void Main(string[] args)
    {
        ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072;      // TLS 1.2
#if TEST
        if (args.Length > 0 && args[0] == "/once") { Test(args); return; }
        if (args.Length > 0 && args[0] == "/check") { Environment.Exit(Core.Check()); return; }
#endif
        Application.EnableVisualStyles();
        bool first; using (Mutex one = new Mutex(true, "AMUpdater_one", out first))
        {
            if (!first) { MessageBox.Show("AM Updater is already open.\n\nIs it an older version? Untick Auto start in its window, right-click its icon by the clock, pick Quit, then open this one again.", "AM Updater " + Core.Mine.ToString(2)); return; }
            if (!Directory.Exists(Core.Home)      // first time: say what it does before it does anything
                && MessageBox.Show("While its window is open, AM Updater looks at am.byrd90.com every hour and installs new test versions of Azeroth Mentor into your WoW Forever AddOns folder.\n\n"
                    + "Privacy: the site counts how many PCs check for updates, without names or addresses. Error reports are sent only if you press Allow in the game. Full text: am.byrd90.com/privacy\n\n"
                    + "Cancel closes it without doing anything.", "AM Updater", MessageBoxButtons.OKCancel, MessageBoxIcon.Information) != DialogResult.OK) return;
            Application.Run(new Win());
        }
    }
#if TEST
    static void Test(string[] a)
    {
        if (a.Length > 2 && a[2] == "live") { try { Core.Update q = Core.Latest(); Console.WriteLine("live: " + Core.InstallLive(Core.Download(q), q, a[1]) + ", now " + Core.Installed(a[1])); } catch (Exception e) { Console.WriteLine("FAILED " + e.GetType().Name + " " + e.Message); } return; }
        if (a.Length > 2 && a[2] == "check") { Console.WriteLine("check " + Core.Check()); return; }
        if (a.Length > 2 && a[2] == "report") { for (int i = 0; i < 4; i++) try { Console.WriteLine("sent: " + Core.SendReport(a[1])); } catch (Exception e) { Console.WriteLine("FAILED " + e); } return; }
        string dir = a[1]; try { Core.Recover(dir); Version h = Core.Installed(dir); Core.Update u = Core.Latest(); Console.WriteLine("have " + h + ", newest " + u.Ver);
            if (h != null && u.Ver <= h) { Console.WriteLine("up to date"); return; } Core.Install(Core.Download(u), u, dir); Console.WriteLine("installed " + Core.Installed(dir)); }
        catch (Exception e) { Console.WriteLine("FAILED: " + e.GetType().Name + ": " + e.Message); }
    }
#endif
}
