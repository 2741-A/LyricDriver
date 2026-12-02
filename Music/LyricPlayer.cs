using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Threading;

namespace LyricPlayer
{
    internal static class Program
    {
        const string MutexName = "LyricPlayer.PBZ.Mutex";
        static readonly string[] Exts = { ".m4a", ".mp3", ".wav", ".flac", ".aac", ".wma" };
        class Song { public string Id; public string Audio; public string Lrc; public string LrcZh; }
        static Dictionary<string, Song> songs = new Dictionary<string, Song>(StringComparer.OrdinalIgnoreCase);
        static string baseDir;
        static MediaElement media;
        static string lastCmd = "";
        static string state = "idle";
        static DateTime lastAliveWrite = DateTime.MinValue;
        static int procCounter = 0;
        static bool loopMode = false;

        [STAThread]
        static void Main()
        {
            bool created = false;
            var mutex = new Mutex(true, MutexName, out created);
            if (!created) return;
            baseDir = AppDomain.CurrentDomain.BaseDirectory;
            try { lastCmd = File.ReadAllText(Path.Combine(baseDir, "command.txt")).Trim(); } catch { }
            try { File.WriteAllText(Path.Combine(baseDir, "status.txt"), "idle|0"); } catch { }
            try { File.WriteAllText(Path.Combine(baseDir, "alive.txt"), (DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() / 1000).ToString()); } catch { }
            ScanSongs();
            var app = new Application();
            var win = new Window();
            win.WindowStyle = WindowStyle.None;
            win.Width = 1; win.Height = 1;
            win.Left = -10000; win.Top = -10000;
            win.ShowInTaskbar = false;
            win.ShowActivated = false;
            media = new MediaElement();
            media.LoadedBehavior = MediaState.Manual;
            media.UnloadedBehavior = MediaState.Manual;
            media.Volume = 1.0;
            win.Content = media;
            win.Show();
            media.MediaEnded += (s, e) => { OnEnded(); };
            media.MediaFailed += (s, e) => { state = "failed"; };
            var timer = new DispatcherTimer();
            timer.Interval = TimeSpan.FromMilliseconds(100);
            timer.Tick += (s, e) => Tick(app);
            timer.Start();
            app.Run();
        }

        static void OnEnded()
        {
            if (loopMode)
            {
                try { media.Position = TimeSpan.Zero; media.Play(); state = "playing"; return; } catch { }
            }
            state = "ended";
        }

        static void ReadSettings()
        {
            try
            {
                var p = Path.Combine(baseDir, "settings.txt");
                if (!File.Exists(p)) return;
                foreach (var line in File.ReadAllLines(p))
                {
                    var i = line.IndexOf('=');
                    if (i <= 0) continue;
                    var k = line.Substring(0, i).Trim().ToLowerInvariant();
                    var v = line.Substring(i + 1).Trim();
                    if (k == "volume")
                    {
                        double vol;
                        if (double.TryParse(v, out vol)) media.Volume = Math.Max(0, Math.Min(1, vol / 100.0));
                    }
                    else if (k == "loop")
                    {
                        loopMode = v == "1" || v.Equals("true", StringComparison.OrdinalIgnoreCase);
                    }
                }
            }
            catch { }
        }

        static string PickAudio(string dir)
        {
            try
            {
                var files = Directory.GetFiles(dir);
                Array.Sort(files, StringComparer.OrdinalIgnoreCase);
                foreach (var f in files)
                    if (Array.IndexOf(Exts, Path.GetExtension(f).ToLowerInvariant()) >= 0) return f;
            }
            catch { }
            return null;
        }

        static bool IsZhLrc(string f)
        {
            return f.EndsWith(".zh.lrc", StringComparison.OrdinalIgnoreCase);
        }

        static string PickLrc(string dir, string audioBase)
        {
            try
            {
                var exact = Path.Combine(dir, audioBase + ".lrc");
                if (File.Exists(exact) && !IsZhLrc(exact)) return exact;
                var lyrics = Path.Combine(dir, "lyrics.lrc");
                if (File.Exists(lyrics)) return lyrics;
                var any = Directory.GetFiles(dir, "*.lrc").Where(f => !IsZhLrc(f)).ToArray();
                Array.Sort(any, StringComparer.OrdinalIgnoreCase);
                if (any.Length > 0) return any[0];
                var sub = Path.Combine(dir, "歌词");
                if (Directory.Exists(sub))
                {
                    var a2 = Directory.GetFiles(sub, "*.lrc").Where(f => !IsZhLrc(f)).ToArray();
                    Array.Sort(a2, StringComparer.OrdinalIgnoreCase);
                    if (a2.Length > 0) return a2[0];
                }
            }
            catch { }
            return null;
        }

        static string PickZhLrc(string dir, string audioBase)
        {
            try
            {
                var exact = Path.Combine(dir, audioBase + ".zh.lrc");
                if (File.Exists(exact)) return exact;
                var any = Directory.GetFiles(dir, "*.zh.lrc");
                Array.Sort(any, StringComparer.OrdinalIgnoreCase);
                if (any.Length > 0) return any[0];
                var sub = Path.Combine(dir, "歌词");
                if (Directory.Exists(sub))
                {
                    var a2 = Directory.GetFiles(sub, "*.zh.lrc");
                    Array.Sort(a2, StringComparer.OrdinalIgnoreCase);
                    if (a2.Length > 0) return a2[0];
                }
            }
            catch { }
            return null;
        }

        static void ScanSongs()
        {
            var map = new Dictionary<string, Song>(StringComparer.OrdinalIgnoreCase);
            try
            {
                var dirs = Directory.GetDirectories(baseDir);
                Array.Sort(dirs, StringComparer.OrdinalIgnoreCase);
                foreach (var dir in dirs)
                {
                    var id = Path.GetFileName(dir);
                    if (id.StartsWith(".")) continue;
                    var audio = PickAudio(dir);
                    if (audio == null) continue;
                    var stem = Path.GetFileNameWithoutExtension(audio);
                    map[id] = new Song { Id = id, Audio = audio, Lrc = PickLrc(dir, stem), LrcZh = PickZhLrc(dir, stem) };
                }
                var files = Directory.GetFiles(baseDir);
                Array.Sort(files, StringComparer.OrdinalIgnoreCase);
                foreach (var f in files)
                {
                    if (Array.IndexOf(Exts, Path.GetExtension(f).ToLowerInvariant()) < 0) continue;
                    var id = Path.GetFileNameWithoutExtension(f);
                    if (map.ContainsKey(id)) continue;
                    map[id] = new Song { Id = id, Audio = f, Lrc = PickLrc(baseDir, id), LrcZh = PickZhLrc(baseDir, id) };
                }
            }
            catch { }
            songs = map;
            try
            {
                var ids = new List<string>(map.Keys);
                ids.Sort(StringComparer.OrdinalIgnoreCase);
                var sb = new StringBuilder();
                foreach (var id in ids) sb.AppendLine(id);
                File.WriteAllText(Path.Combine(baseDir, "songs.txt"), sb.ToString());
            }
            catch { }
        }

        static string NormName(string s)
        {
            var sb = new StringBuilder();
            foreach (var ch in s)
                if (char.IsLetterOrDigit(ch)) sb.Append(char.ToLowerInvariant(ch));
            return sb.ToString();
        }

        static int NameScore(string a, string b)
        {
            var na = NormName(a); var nb = NormName(b);
            if (na.Length < 2 || nb.Length < 2) return 0;
            if (na == nb) return 100;
            if (na.Contains(nb) || nb.Contains(na))
            {
                var shorter = Math.Min(na.Length, nb.Length);
                return 70 + Math.Min(20, shorter);
            }
            return 0;
        }

        static string BestMatch(List<string> candidates, Func<string, string> key, string target, int need)
        {
            string best = null; int bestScore = 0, ties = 0;
            foreach (var c in candidates)
            {
                var score = NameScore(key(c), target);
                if (score > bestScore) { bestScore = score; best = c; ties = 1; }
                else if (score == bestScore && score > 0) ties++;
            }
            return bestScore >= need && ties == 1 ? best : null;
        }

        static void OrganizeSongs()
        {
            int movedSongs = 0, movedLyrics = 0;
            var autoLrc = Path.Combine(baseDir, "current.lrc");
            try
            {
                var looseAudio = new List<string>();
                foreach (var f in Directory.GetFiles(baseDir))
                    if (Array.IndexOf(Exts, Path.GetExtension(f).ToLowerInvariant()) >= 0) looseAudio.Add(f);
                looseAudio.Sort(StringComparer.OrdinalIgnoreCase);
                var looseLrc = new List<string>();
                foreach (var f in Directory.GetFiles(baseDir, "*.lrc"))
                    if (!string.Equals(f, autoLrc, StringComparison.OrdinalIgnoreCase)) looseLrc.Add(f);
                looseLrc.Sort(StringComparer.OrdinalIgnoreCase);

                foreach (var audio in looseAudio)
                {
                    var baseName = Path.GetFileNameWithoutExtension(audio).Trim();
                    if (baseName.Length == 0) continue;
                    var dir = Path.Combine(baseDir, baseName);
                    if (Directory.Exists(dir) && PickAudio(dir) != null) continue;
                    try
                    {
                        if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                        var dest = Path.Combine(dir, Path.GetFileName(audio));
                        if (!File.Exists(dest)) { File.Move(audio, dest); movedSongs++; }
                        var lrc = BestMatch(looseLrc, Path.GetFileNameWithoutExtension, baseName, 70);
                        if (lrc != null)
                        {
                            var dl = Path.Combine(dir, Path.GetFileName(lrc));
                            if (!File.Exists(dl)) { File.Move(lrc, dl); movedLyrics++; }
                            looseLrc.Remove(lrc);
                        }
                    }
                    catch { }
                }
                foreach (var lrc in looseLrc.ToArray())
                {
                    var lbase = Path.GetFileNameWithoutExtension(lrc).Trim();
                    string bestDir = null; int bestScore = 0, ties = 0;
                    try
                    {
                        foreach (var d in Directory.GetDirectories(baseDir))
                        {
                            var score = NameScore(Path.GetFileName(d), lbase);
                            if (score > bestScore) { bestScore = score; bestDir = d; ties = 1; }
                            else if (score == bestScore && score > 0) ties++;
                        }
                    }
                    catch { }
                    if (bestDir != null && bestScore >= 70 && ties == 1)
                    {
                        try
                        {
                            var dl = Path.Combine(bestDir, Path.GetFileName(lrc));
                            if (!File.Exists(dl)) { File.Move(lrc, dl); movedLyrics++; }
                        }
                        catch { }
                    }
                }
            }
            catch { }
            ScanSongs();
            try { File.WriteAllText(Path.Combine(baseDir, "organize_result.txt"), "songs=" + movedSongs + " lyrics=" + movedLyrics); } catch { }
        }

        static string ResolveSong(string name)
        {
            Song s;
            if (songs.TryGetValue(name, out s)) return s.Audio;
            if (name.IndexOf('/') >= 0 || name.IndexOf('\\') >= 0) return name;
            foreach (var ext in Exts)
            {
                var p = Path.Combine(baseDir, name + ext);
                if (File.Exists(p)) return p;
            }
            return null;
        }

        static bool TryLrcLine(string raw, out string stamp, out string key, out string text)
        {
            stamp = null; key = null; text = null;
            if (string.IsNullOrEmpty(raw) || raw[0] != '[') return false;
            int close = raw.IndexOf(']');
            if (close < 0) return false;
            var time = raw.Substring(1, close - 1);
            var parts = time.Split(':');
            if (parts.Length != 2) return false;
            double mm, ss;
            if (!double.TryParse(parts[0], NumberStyles.Float, CultureInfo.InvariantCulture, out mm)) return false;
            if (!double.TryParse(parts[1], NumberStyles.Float, CultureInfo.InvariantCulture, out ss)) return false;
            stamp = "[" + time + "]";
            key = Math.Round(mm * 60 + ss, 2).ToString("0.00", CultureInfo.InvariantCulture);
            text = raw.Substring(close + 1).Trim();
            return true;
        }

        static readonly string[] CreditLabels = {
            "作词", "作曲", "编曲", "制作人", "监制", "出品", "演唱", "原唱", "翻唱", "歌手", "人声", "合声", "和声",
            "伴唱", "配唱", "电吉他", "吉他", "电贝司", "贝斯", "架子鼓", "鼓", "打击乐", "钢琴", "弦乐",
            "小提琴", "大提琴", "长笛", "二胡", "琵琶", "古筝", "合唱", "乐队", "乐团", "管弦",
            "录音棚", "录音师", "录音", "混音", "母带", "音频", "后期", "制谱", "填词", "企划", "统筹",
            "策划", "宣传", "发行", "版权", "视觉", "美术", "设计", "翻译", "校对", "歌词", "音乐总监",
            "Vocal", "Choir", "Orchestra", "Band", "Guitar", "Bass", "Drums", "Piano", "Strings",
            "Violin", "Cello", "Flute", "Recording", "Studio", "Engineer", "Mixing", "Mastering",
            "Producer", "Produced", "Composer", "Arranger", "Lyricist", "Lyrics", "Copyist", "Editing",
            "Editor", "Backing", "Artist", "Performer", "Music", "Sound"
        };

        static bool IsCreditLine(string t)
        {
            t = (t ?? "").Trim();
            if (t.Length == 0) return false;
            // Credit rows are almost always "label：value" (or "label: value").
            // Match a credit keyword in the part before the colon, so ordinary
            // lyric lines that merely contain a colon are left alone.
            int colon = t.IndexOf('：');
            int ascii = t.IndexOf(':');
            if (colon < 0 || (ascii >= 0 && ascii < colon)) colon = ascii;
            if (colon > 0)
            {
                var head = t.Substring(0, colon).Replace(" ", "").Replace("　", "").Replace("\t", "");
                foreach (var p in CreditLabels)
                    if (head.IndexOf(p, StringComparison.OrdinalIgnoreCase) >= 0) return true;
            }
            string[] prefixes = {
                "作词", "作曲", "编曲", "制作人", "演唱", "合声", "吉他", "混音", "母带", "出品", "人声", "弦乐", "录音", "翻译贡献",
                "Vocal", "Strings", "Mixing", "Mastering", "Produced", "Lyrics", "Composer", "Arranger", "Guitar"
            };
            foreach (var p in prefixes)
                if (t.StartsWith(p, StringComparison.OrdinalIgnoreCase)) return true;
            return false;
        }

        static void WriteCurrentLrc(string id)
        {
            Song s;
            var target = Path.Combine(baseDir, "current.lrc");
            try
            {
                if (!songs.TryGetValue(id, out s) || s.Lrc == null)
                {
                    File.WriteAllText(target, "");
                    return;
                }
                var zh = new Dictionary<string, string>(StringComparer.Ordinal);
                if (!string.IsNullOrEmpty(s.LrcZh) && File.Exists(s.LrcZh))
                {
                    foreach (var raw in File.ReadAllLines(s.LrcZh))
                    {
                        string stamp, key, text;
                        if (TryLrcLine(raw, out stamp, out key, out text) && text.Length > 0 && !IsCreditLine(text))
                            zh[key] = text;
                    }
                }
                var outLines = new List<string>();
                foreach (var raw in File.ReadAllLines(s.Lrc))
                {
                    string stamp, key, text;
                    if (!TryLrcLine(raw, out stamp, out key, out text)) continue;
                    if (text.Length == 0 || IsCreditLine(text)) continue;
                    string tr;
                    if (zh.TryGetValue(key, out tr) && !string.IsNullOrEmpty(tr) && !string.Equals(tr, text, StringComparison.Ordinal))
                        text = text + "\u0001" + tr;
                    outLines.Add(stamp + text);
                }
                File.WriteAllText(target, string.Join("\n", outLines), new UTF8Encoding(false));
            }
            catch
            {
                try { File.WriteAllText(target, ""); } catch { }
            }
        }

        static bool GameRunning()
        {
            try
            {
                var procs = Process.GetProcessesByName("PBZ");
                if (procs.Length > 0)
                {
                    foreach (var p in procs)
                    {
                        try { if (p.MainWindowHandle != IntPtr.Zero) return true; } catch { }
                    }
                }
                try
                {
                    var hb = Path.Combine(baseDir, "heartbeat.txt");
                    if (File.Exists(hb) && (DateTime.UtcNow - File.GetLastWriteTimeUtc(hb)).TotalSeconds <= 1.2) return true;
                }
                catch { }
                return false;
            }
            catch { return true; }
        }

        static void Tick(Application app)
        {
            procCounter++;
            if (!GameRunning())
            {
                StopMedia();
                WriteStatus("stopped|0");
                app.Shutdown();
                return;
            }
            ReadSettings();
            try
            {
                var p = Path.Combine(baseDir, "command.txt");
                if (File.Exists(p))
                {
                    var cmd = File.ReadAllText(p).Trim();
                    if (cmd.Length > 0 && cmd != lastCmd)
                    {
                        lastCmd = cmd;
                        var parts = cmd.Split('|');
                        if (parts[0] == "play" && parts.Length >= 3)
                        {
                            var id = parts[2];
                            string path = ResolveSong(id);
                            if (!string.IsNullOrEmpty(path))
                            {
                                WriteCurrentLrc(id);
                                try
                                {
                                    try { media.Stop(); } catch { }
                                    media.Source = new Uri(path);
                                    try { media.Position = TimeSpan.Zero; } catch { }
                                    media.Play();
                                    state = "playing";
                                    // Tell the driver immediately that this is a fresh play at 0:00.
                                    // Otherwise it can read the previous song's last position
                                    // (e.g. 220s) and jump straight to the final lyric line.
                                    WriteStatus("playing|0");
                                }
                                catch { state = "failed"; }
                            }
                            else state = "failed";
                        }
                        else if (parts[0] == "stop")
                        {
                            StopMedia();
                            state = "stopped";
                        }
                        else if (parts[0] == "scan")
                        {
                            ScanSongs();
                        }
                        else if (parts[0] == "organize")
                        {
                            OrganizeSongs();
                        }
                    }
                }
            }
            catch { }
            long posMs = 0;
            try { posMs = (long)media.Position.TotalMilliseconds; } catch { }
            try
            {
                if (state == "playing" && media.NaturalDuration.HasTimeSpan &&
                    media.Position >= media.NaturalDuration.TimeSpan - TimeSpan.FromMilliseconds(150))
                {
                    OnEnded();
                }
            }
            catch { }
            WriteStatus(state + "|" + posMs);
            if ((DateTime.UtcNow - lastAliveWrite).TotalSeconds >= 1)
            {
                lastAliveWrite = DateTime.UtcNow;
                try { File.WriteAllText(Path.Combine(baseDir, "alive.txt"), (DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() / 1000).ToString()); } catch { }
            }
        }

        static void StopMedia()
        {
            try { media.Stop(); media.Source = null; } catch { }
        }

        static void WriteStatus(string s)
        {
            try { File.WriteAllText(Path.Combine(baseDir, "status.txt"), s); } catch { }
        }
    }
}
