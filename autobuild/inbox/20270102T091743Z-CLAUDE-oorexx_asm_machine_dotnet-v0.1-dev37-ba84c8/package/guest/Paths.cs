// Paths.cs - System.IO.Path, StringReader, StringWriter, the writers of the console, and what differs between systems (dev32).
// Path works on text: it opens nothing and looks for no file.  Which rules it follows, those of Windows or of Linux, the host says
// (CilConsole~system); a program cannot change it.  Linux: measured on .NET 10 and 11 (csharp112.cs).  Windows: from the published source of
// .NET 10, which was compiled as it is and asked the same on Linux (csharp112.windows); it was not measured on a Windows machine.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Threading.Tasks;
using Alchemy;
namespace System.IO
{
    public static class Path
    {
        static readonly bool w = Kernel.Windows();
        public static readonly char DirectorySeparatorChar = w ? '\\' : '/';
        public static readonly char AltDirectorySeparatorChar = '/';
        public static readonly char VolumeSeparatorChar = w ? ':' : '/';
        public static readonly char PathSeparator = w ? ';' : ':';
        static bool Sep(char c) { return c == '/' || w && c == '\\'; }
        static string S { get { return w ? "\\" : "/"; } }
        static string X(ReadOnlySpan<char> s) { return s.ToString(); }
        static ReadOnlySpan<char> Y(string s) { return MemoryExtensions.AsSpan(s); }
        static void Need(object v, string name) { if (v == null) throw new ArgumentNullException(name); }
        static bool Drive(string p) { return p.Length >= 2 && p[1] == ':' && ((p[0] | 32) >= 'a' && (p[0] | 32) <= 'z'); }
        static bool Nothing(string p) { if (p == null) return true; if (!w) return p.Length == 0; foreach (char c in p) if (c != ' ') return false; return true; }
        static bool Extended(string p) { return p.Length >= 4 && p[0] == '\\' && (p[1] == '\\' || p[1] == '?') && p[2] == '?' && p[3] == '\\'; }
        static bool Device(string p) { return Extended(p) || p.Length >= 4 && Sep(p[0]) && Sep(p[1]) && (p[2] == '.' || p[2] == '?') && Sep(p[3]); }
        // how long the root is: /, C:\, C:, \\server\share, \\?\C:\
        static int Root(string p)
        {
            int n = p.Length, i = 0;
            if (!w) return n > 0 && p[0] == '/' ? 1 : 0;
            bool device = Device(p), unc = device && n >= 8 && Sep(p[7]) && p[4] == 'U' && p[5] == 'N' && p[6] == 'C';
            if ((!device || unc) && n > 0 && Sep(p[0]))
            {
                if (!unc && (n < 2 || !Sep(p[1]))) return 1;
                i = unc ? 8 : 2; int k = 2;
                while (i < n && (!Sep(p[i]) || --k > 0)) i++;
            }
            else if (device) { i = 4; while (i < n && !Sep(p[i])) i++; if (i < n && i > 4) i++; }
            else if (Drive(p)) { i = 2; if (n > 2 && Sep(p[2])) i++; }
            return i;
        }
        static bool Partly(string p) { if (!w) return !IsPathRooted(p); if (p.Length < 2) return true; if (Sep(p[0])) return !(p[1] == '?' || Sep(p[1])); return !(p.Length >= 3 && Drive(p) && Sep(p[2])); }
        static string Normal(string p)
        {
            if (string.IsNullOrEmpty(p)) return p;
            var b = new StringBuilder(); int i = 0; bool unc = w && Sep(p[0]);
            if (unc) { b.Append(S); i = 1; }
            for (; i < p.Length; i++) { char c = p[i]; if (Sep(c)) { if (i + 1 < p.Length && Sep(p[i + 1])) continue; b.Append(S); } else b.Append(c); }
            return b.ToString();
        }
        public static char[] GetInvalidFileNameChars() { return w ? Low("\"<>|\0", ":*?\\/") : new char[] { '\0', '/' }; }
        public static char[] GetInvalidPathChars() { return w ? Low("|\0", "") : new char[] { '\0' }; }
        static char[] Low(string before, string after) { var l = new List<char>(before); for (int i = 1; i < 32; i++) l.Add((char)i); l.AddRange(after); return l.ToArray(); }
        public static bool IsPathRooted(string path) { return path != null && path.Length > 0 && (Sep(path[0]) || w && Drive(path)); }
        public static bool IsPathRooted(ReadOnlySpan<char> path) { return IsPathRooted(X(path)); }
        public static bool IsPathFullyQualified(string path) { Need(path, "path"); return !Partly(path); }
        public static bool IsPathFullyQualified(ReadOnlySpan<char> path) { return !Partly(X(path)); }
        public static string GetPathRoot(string path) { if (Nothing(path)) return null; return Normal(path.Substring(0, Root(path))); }
        public static ReadOnlySpan<char> GetPathRoot(ReadOnlySpan<char> path) { string p = X(path); return Nothing(p) ? default(ReadOnlySpan<char>) : path.Slice(0, Root(p)); }
        static int Folder(string p) { int r = Root(p), e = p.Length; if (e <= r) return -1; while (e > r && !Sep(p[--e])) ; while (e > r && Sep(p[e - 1])) e--; return e; }
        public static string GetDirectoryName(string path) { if (Nothing(path)) return null; int e = Folder(path); return e < 0 ? null : Normal(path.Substring(0, e)); }
        public static ReadOnlySpan<char> GetDirectoryName(ReadOnlySpan<char> path) { string p = X(path); if (Nothing(p)) return default(ReadOnlySpan<char>); int e = Folder(p); return e < 0 ? default(ReadOnlySpan<char>) : path.Slice(0, e); }
        static int Name(string p) { int r = Nothing(p) ? 0 : Root(p), i = p.Length - 1; while (i >= 0 && !Sep(p[i])) i--; return i < r ? r : i + 1; }
        static int Dot(string p) { for (int i = p.Length - 1; i >= 0; i--) { if (p[i] == '.') return i; if (Sep(p[i])) return -1; } return -1; }
        public static string GetFileName(string path) { return path == null ? null : path.Substring(Name(path)); }
        public static ReadOnlySpan<char> GetFileName(ReadOnlySpan<char> path) { return path.Slice(Name(X(path))); }
        public static string GetFileNameWithoutExtension(string path) { if (path == null) return null; string n = GetFileName(path); int i = n.LastIndexOf('.'); return i < 0 ? n : n.Substring(0, i); }
        public static ReadOnlySpan<char> GetFileNameWithoutExtension(ReadOnlySpan<char> path) { return Y(GetFileNameWithoutExtension(X(path))); }
        public static string GetExtension(string path) { if (path == null) return null; int i = Dot(path); return i < 0 || i == path.Length - 1 ? "" : path.Substring(i); }
        public static ReadOnlySpan<char> GetExtension(ReadOnlySpan<char> path) { return Y(GetExtension(X(path))); }
        public static bool HasExtension(string path) { if (path == null) return false; int i = Dot(path); return i >= 0 && i != path.Length - 1; }
        public static bool HasExtension(ReadOnlySpan<char> path) { return HasExtension(X(path)); }
        public static string ChangeExtension(string path, string extension) { if (path == null) return null; if (path.Length == 0) return ""; int i = Dot(path); string s = i < 0 ? path : path.Substring(0, i); return extension == null ? s : extension.StartsWith(".", StringComparison.Ordinal) ? s + extension : s + "." + extension; }
        static string Two(string a, string b) { return Sep(a[a.Length - 1]) || Sep(b[0]) ? a + b : a + S + b; }
        static string Comb(string a, string b) { if (a.Length == 0) return b; if (b.Length == 0) return a; return IsPathRooted(b) ? b : Two(a, b); }
        public static string Combine(string path1, string path2) { Need(path1, "path1"); Need(path2, "path2"); return Comb(path1, path2); }
        public static string Combine(string path1, string path2, string path3) { Need(path1, "path1"); Need(path2, "path2"); Need(path3, "path3"); return Comb(Comb(path1, path2), path3); }
        public static string Combine(string path1, string path2, string path3, string path4) { Need(path1, "path1"); Need(path2, "path2"); Need(path3, "path3"); Need(path4, "path4"); return Comb(Comb(Comb(path1, path2), path3), path4); }
        public static string Combine(params string[] paths) { Need(paths, "paths"); string r = ""; foreach (string p in paths) { Need(p, "paths"); r = Comb(r, p); } return r; }
        public static string Combine(ReadOnlySpan<string> paths) { return Combine(paths.ToArray()); }
        static string Joined(string a, string b) { if (string.IsNullOrEmpty(a)) return b ?? ""; if (string.IsNullOrEmpty(b)) return a; return Two(a, b); }
        public static string Join(string path1, string path2) { return Joined(path1, path2); }
        public static string Join(string path1, string path2, string path3) { return Joined(Joined(path1, path2), path3); }
        public static string Join(string path1, string path2, string path3, string path4) { return Joined(Joined(Joined(path1, path2), path3), path4); }
        public static string Join(params string[] paths) { Need(paths, "paths"); string r = ""; foreach (string p in paths) r = Joined(r, p); return r; }
        public static string Join(ReadOnlySpan<string> paths) { return Join(paths.ToArray()); }
        public static string Join(ReadOnlySpan<char> path1, ReadOnlySpan<char> path2) { return Joined(X(path1), X(path2)); }
        public static string Join(ReadOnlySpan<char> path1, ReadOnlySpan<char> path2, ReadOnlySpan<char> path3) { return Joined(Joined(X(path1), X(path2)), X(path3)); }
        public static string Join(ReadOnlySpan<char> path1, ReadOnlySpan<char> path2, ReadOnlySpan<char> path3, ReadOnlySpan<char> path4) { return Joined(Joined(Joined(X(path1), X(path2)), X(path3)), X(path4)); }
        public static bool EndsInDirectorySeparator(string path) { return !string.IsNullOrEmpty(path) && Sep(path[path.Length - 1]); }
        public static bool EndsInDirectorySeparator(ReadOnlySpan<char> path) { return EndsInDirectorySeparator(X(path)); }
        public static string TrimEndingDirectorySeparator(string path) { return EndsInDirectorySeparator(path) && path.Length != Root(path) ? path.Substring(0, path.Length - 1) : path; }
        public static ReadOnlySpan<char> TrimEndingDirectorySeparator(ReadOnlySpan<char> path) { string p = X(path); return path.Slice(0, TrimEndingDirectorySeparator(p).Length); }
        // . and .. and doubled separators taken out behind the root
        static string Plain(string p, int root)
        {
            int skip = root; if (Sep(p[skip - 1])) skip--;
            var b = new StringBuilder(p.Substring(0, skip));
            for (int i = skip; i < p.Length; i++)
            {
                char c = p[i];
                if (Sep(c) && i + 1 < p.Length)
                {
                    if (Sep(p[i + 1])) continue;
                    if (p[i + 1] == '.' && (i + 2 == p.Length || Sep(p[i + 2]))) { i++; continue; }
                    if (i + 2 < p.Length && p[i + 1] == '.' && p[i + 2] == '.' && (i + 3 == p.Length || Sep(p[i + 3])))
                    {
                        int s = b.Length - 1; while (s >= skip && !Sep(b[s])) s--;
                        b.Length = s < skip ? skip : i + 3 >= p.Length && s == skip ? s + 1 : s;
                        i += 2; continue;
                    }
                }
                if (w && c == '/') c = '\\';
                b.Append(c);
            }
            if (skip != root && b.Length < root) b.Append(p[root - 1]);
            return b.ToString();
        }
        static string Full(string p)
        {
            if (!w) { if (!IsPathRooted(p)) p = Comb(Kernel.Folder(), p); p = Plain(p, 1); return p.Length == 0 ? "/" : p; }
            if (Extended(p)) return p;
            p = p.Replace('/', '\\');                     // Windows itself does it
            if (Partly(p))
            {
                string here = Kernel.Folder();
                if (Drive(p) && (!Drive(here) || (here[0] | 32) != (p[0] | 32))) Kernel.Refuse("the full path of " + p, "A drive has a current folder of its own; only that of the drive the program runs on is known.");
                if (Drive(p) && p.Length == 2) p = here; else p = Sep(p[0]) ? here.Substring(0, Root(here)) + p.Substring(1) : Two(here, Drive(p) ? p.Substring(2) : p);
            }
            if (Device(p)) Kernel.Refuse("the full path of a device (" + p + ")", "Drives and shares are modelled.");
            p = Plain(p, Root(p));
            int end = p.Length; while (end > Root(p) && (p[end - 1] == ' ' || p[end - 1] == '.')) end--;      // Windows itself cuts these
            return p.Substring(0, end);
        }
        static void Real(string path, string name) { if (Nothing(path)) throw new ArgumentException(w ? "The path is empty." : "The value cannot be an empty string.", name); if (path.IndexOf('\0') >= 0) throw new ArgumentException("Null character in path.", name); }
        public static string GetFullPath(string path) { Need(path, "path"); Real(path, "path"); return Full(path); }
        public static string GetFullPath(string path, string basePath)
        {
            Need(path, "path"); Need(basePath, "basePath");
            if (!IsPathFullyQualified(basePath)) throw new ArgumentException("Basepath argument is not fully qualified.", "basePath");
            if (basePath.IndexOf('\0') >= 0 || path.IndexOf('\0') >= 0) throw new ArgumentException("Null character in path.");
            if (IsPathFullyQualified(path)) return Full(path);
            if (!w) return Full(Comb(basePath, path));
            if (Nothing(path)) return basePath;
            if (Device(basePath)) Kernel.Refuse("GetFullPath with a device as its base", "Drives and shares are modelled.");
            if (Sep(path[0])) return Full(Joined(GetPathRoot(basePath), path.Substring(1)));
            if (Drive(path)) return Full(Drive(basePath) && (basePath[0] | 32) == (path[0] | 32) ? Joined(basePath, path.Substring(2)) : path.Insert(2, "\\"));
            return Full(Two(basePath, path));
        }
        static char Case(char c) { return w ? char.ToUpperInvariant(c) : c; }
        public static string GetRelativePath(string relativeTo, string path)
        {
            Need(relativeTo, "relativeTo"); Need(path, "path");
            if (Nothing(relativeTo)) throw new ArgumentException("The path is empty.", "relativeTo"); if (Nothing(path)) throw new ArgumentException("The path is empty.", "path");
            string a = GetFullPath(relativeTo), b = GetFullPath(path); int r = Root(a);
            if (r != Root(b)) return b; for (int i = 0; i < r; i++) if (Case(a[i]) != Case(b[i])) return b;
            int k = 0; while (k < a.Length && k < b.Length && Case(a[k]) == Case(b[k])) k++;
            if (k > 0 && !(k == a.Length && (k == b.Length || Sep(b[k])) || k == b.Length && Sep(a[k]))) while (k > 0 && !Sep(a[k - 1])) k--;
            if (k == 0) return b;
            int na = a.Length, nb = b.Length; if (EndsInDirectorySeparator(a)) na--; bool tail = EndsInDirectorySeparator(b); if (tail) nb--;
            if (na == nb && k >= na) return ".";
            var s = new StringBuilder();
            if (k < na) { s.Append(".."); for (int i = k + 1; i < na; i++) if (Sep(a[i])) s.Append(S).Append(".."); }
            else if (Sep(b[k])) k++;
            int d = nb - k; if (tail) d++;
            if (d > 0) { if (s.Length > 0) s.Append(S); s.Append(b.Substring(k, d)); }
            return s.ToString();
        }
        public static string GetRandomFileName() { var r = new Random(); var b = new StringBuilder(); for (int i = 0; i < 12; i++) b.Append(i == 8 ? '.' : "abcdefghijklmnopqrstuvwxyz012345"[r.Next(32)]); return b.ToString(); }
    }
}
