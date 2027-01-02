// The chip's own source (dev33): System.Uri, no more than a strict part of it.  Served: an absolute address of http or
// https whose text .NET keeps as it is.  A percent sign, a letter outside ASCII, a user name, a dot segment, IPv6, another
// scheme or a relative address is refused by name: for these .NET has rules of its own that are not written here.
// Design: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections.Generic;
using System.Text;
using Alchemy;
namespace System
{
    public class UriFormatException : FormatException
    {
        public UriFormatException() { }
        public UriFormatException(string textString) : base(textString) { }
        public UriFormatException(string textString, Exception e) : base(textString, e) { }
    }
    public class Uri : IEquatable<Uri>
    {
        public static readonly string UriSchemeHttp = "http", UriSchemeHttps = "https", UriSchemeFile = "file", UriSchemeFtp = "ftp", UriSchemeMailto = "mailto", SchemeDelimiter = "://";
        string text, scheme, host, path, query, fragment; int port; bool number;
        Uri() { }
        public Uri(string uriString) { Kernel.Need(uriString, "uriString"); Must(uriString); }
        public Uri(string uriString, UriKind uriKind) { Kernel.Need(uriString, "uriString"); Kind(uriKind); Must(uriString); }
        public Uri(Uri baseUri, string relativeUri)
        {
            Kernel.Need(baseUri, "baseUri"); if (string.IsNullOrEmpty(relativeUri)) { Must(baseUri.AbsoluteUri); return; }
            string r = relativeUri; int colon = r.IndexOf(':'), end = r.IndexOfAny(new[] { '/', '?', '#' });
            if (r[0] == ' ' || r[r.Length - 1] == ' ' || r.IndexOf('\\') >= 0) Kernel.Refuse("the relative address \"" + r + "\"", "A space at an end and a backslash are not modelled.");
            if (colon >= 0 && (end < 0 || colon < end)) { Must(r); return; }
            string at = baseUri.scheme + "://" + baseUri.Authority;
            if (r.StartsWith("//", StringComparison.Ordinal)) Must(baseUri.scheme + ":" + r);
            else if (r[0] == '/') Must(at + r);
            else if (r[0] == '?') Must(at + baseUri.path + r);
            else if (r[0] == '#') Must(at + baseUri.path + baseUri.query + r);
            else Must(at + baseUri.path.Substring(0, baseUri.path.LastIndexOf('/') + 1) + r);
        }
        public Uri(Uri baseUri, Uri relativeUri) { Kernel.Need(baseUri, "baseUri"); Kernel.Need(relativeUri, "relativeUri"); Must(relativeUri.text); }
        static void Kind(UriKind k)
        {
            if (k < UriKind.RelativeOrAbsolute || k > UriKind.Relative) throw new ArgumentException("The value '" + (int)k + "' passed for the UriKind parameter is invalid.");
            if (k != UriKind.Absolute) Kernel.Refuse("UriKind." + k, "Absolute addresses of http and https are modelled: UriKind.Absolute.");
        }
        void Must(string s) { string why = Read(s); if (why != null) throw new UriFormatException("Invalid URI: " + why); }
        static void Odd(string s, string what) { Kernel.Refuse("the address \"" + s + "\": " + what, "A plain absolute address of http or https is modelled."); }
        const string Form = "The format of the URI could not be determined.", Place = "The Authority/Host could not be parsed.", Name = "The hostname could not be parsed.", Port_ = "Invalid port specified.";
        // null, or the end of the text .NET has for what is wrong
        string Read(string s)
        {
            text = s; if (s.Length == 0) return "The URI is empty.";
            foreach (char x in s) if (x < ' ' || x > '~' || x == '\\') Odd(s, "a character that .NET writes in another way");
            string t = s.Trim(' '); if (t.Length == 0) return Form;
            if (t[0] == '/') Odd(s, "one that begins with a slash, which .NET on Linux takes for a file");
            int c = t.IndexOf(':'), e = t.IndexOfAny(new[] { '/', '?', '#' });
            if (c < 0) return Form;
            if (e >= 0 && e < c) Odd(s, "a colon that ends no scheme");
            scheme = t.Substring(0, c).ToLowerInvariant(); if (scheme != "http" && scheme != "https") Odd(s, "a scheme that is not http or https");
            t = t.Substring(c + 1);
            if (!t.StartsWith("//", StringComparison.Ordinal)) { if (t.Length > 0 && t[0] != '/') Odd(s, "no slashes after the scheme"); return Place; }
            t = t.Substring(2); e = t.IndexOfAny(new[] { '/', '?', '#' }); if (e < 0) e = t.Length;
            string who = t.Substring(0, e), rest = t.Substring(e); if (who.Length == 0) return Name;
            if (who.IndexOfAny(new[] { '@', '[', ']', '%' }) >= 0) Odd(s, "a user name, IPv6 or a percent sign before the path");
            port = scheme == "http" ? 80 : 443; c = who.IndexOf(':');
            if (c >= 0)
            {
                string p = who.Substring(c + 1); who = who.Substring(0, c); int n = 0;
                foreach (char x in p) { if (x < '0' || x > '9') return Port_; n = n * 10 + (x - '0'); if (n > 65535) return Port_; }
                if (p.Length > 0) port = n;
            }
            foreach (char x in who) if (x == ' ') return Name;
            host = who.ToLowerInvariant(); string[] parts = host.Split('.'); if (host.Length > 250 || host == "loopback") Odd(s, "its host");
            foreach (string p in parts)
            {
                if (p.Length == 0 || p.Length > 63 || p[0] == '-' || p[p.Length - 1] == '-' || p.StartsWith("xn--", StringComparison.Ordinal)) Odd(s, "its host");
                foreach (char x in p) if (!(x >= 'a' && x <= 'z' || x >= '0' && x <= '9' || x == '-')) Odd(s, "its host");
            }
            char last = parts[parts.Length - 1][0];
            if (last >= '0' && last <= '9')
            {
                if (parts.Length != 4) Odd(s, "its host, a number");
                foreach (string p in parts) { int v; if (p.Length > 3 || p.Length > 1 && p[0] == '0' || !int.TryParse(p, out v) || v > 255) Odd(s, "its host, a number"); }
                number = true;
            }
            foreach (char x in rest) if ("\"<>^`{|}%[] ".IndexOf(x) >= 0) Odd(s, "a character that .NET writes in another way");
            fragment = query = ""; e = rest.IndexOf('#'); if (e >= 0) { fragment = rest.Substring(e); rest = rest.Substring(0, e); }
            e = rest.IndexOf('?'); if (e >= 0) { query = rest.Substring(e); rest = rest.Substring(0, e); }
            path = rest.Length == 0 ? "/" : rest;
            foreach (string p in path.Split('/')) if (p == "." || p == "..") Odd(s, "a dot segment in its path");
            return null;
        }
        public static bool TryCreate(string uriString, UriKind uriKind, out Uri result)
        {
            result = null; if (uriString == null) return false;
            Kind(uriKind); var u = new Uri(); if (u.Read(uriString) != null) return false;
            result = u; return true;
        }
        public string Scheme { get { return scheme; } }
        public string Host { get { return host; } }
        public string DnsSafeHost { get { return host; } }
        public string IdnHost { get { return host; } }
        public int Port { get { return port; } }
        public bool IsDefaultPort { get { return port == (scheme == "http" ? 80 : 443); } }
        public string Authority { get { return IsDefaultPort ? host : host + ":" + port; } }
        public string AbsolutePath { get { return path; } }
        public string LocalPath { get { return path; } }
        public string Query { get { return query; } }
        public string Fragment { get { return fragment; } }
        public string PathAndQuery { get { return path + query; } }
        public string AbsoluteUri { get { return Key + fragment; } }
        public string OriginalString { get { return text; } }
        public string UserInfo { get { return ""; } }
        public bool IsAbsoluteUri { get { return true; } }
        public bool IsFile { get { return false; } }
        public bool IsUnc { get { return false; } }
        public bool UserEscaped { get { return false; } }
        public bool IsLoopback { get { return host == "localhost" || number && host.StartsWith("127.", StringComparison.Ordinal); } }
        public UriHostNameType HostNameType { get { return number ? UriHostNameType.IPv4 : UriHostNameType.Dns; } }
        public string[] Segments
        {
            get { var l = new List<string>(); int b = 0; for (int i = 0; i < path.Length; i++) if (path[i] == '/' || i == path.Length - 1) { l.Add(path.Substring(b, i + 1 - b)); b = i + 1; } return l.ToArray(); }
        }
        string Key { get { return scheme + "://" + Authority + path + query; } }
        public string GetLeftPart(UriPartial part)
        {
            if (part == UriPartial.Scheme) return scheme + "://"; if (part == UriPartial.Authority) return scheme + "://" + Authority;
            if (part == UriPartial.Path) return scheme + "://" + Authority + path; if (part == UriPartial.Query) return Key;
            throw new ArgumentException("The value '" + (int)part + "' passed for the UriPartial parameter is invalid.", "part");
        }
        public override string ToString() { return AbsoluteUri; }
        public override bool Equals(object comparand)
        {
            var u = comparand as Uri; if ((object)u == null) { var s = comparand as string; if (s == null) return false; u = new Uri(); if (u.Read(s) != null) return false; }
            return Key == u.Key;
        }
        public bool Equals(Uri other) { return (object)other != null && Key == other.Key; }
        public override int GetHashCode() { return Key.GetHashCode(); }
        public static bool operator ==(Uri uri1, Uri uri2) { return (object)uri1 == (object)uri2 || (object)uri1 != null && (object)uri2 != null && uri1.Key == uri2.Key; }
        public static bool operator !=(Uri uri1, Uri uri2) { return !(uri1 == uri2); }
        public static bool CheckSchemeName(string schemeName)
        {
            if (string.IsNullOrEmpty(schemeName) || !Letter(schemeName[0])) return false;
            foreach (char c in schemeName) if (!Letter(c) && !(c >= '0' && c <= '9') && c != '+' && c != '-' && c != '.') return false;
            return true;
        }
        static bool Letter(char c) { return c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z'; }
        public static bool IsHexDigit(char character) { return Value(character) >= 0; }
        static int Value(char c) { return c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : c >= 'A' && c <= 'F' ? c - 'A' + 10 : -1; }
        public static string EscapeDataString(string stringToEscape)
        {
            Kernel.Need(stringToEscape, "stringToEscape"); var b = new StringBuilder(); string s = stringToEscape;
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i]; if (Letter(c) || c >= '0' && c <= '9' || c == '-' || c == '.' || c == '_' || c == '~') { b.Append(c); continue; }
                string one;
                if (!char.IsSurrogate(c)) one = c.ToString();
                else { if (i + 1 < s.Length && char.IsSurrogatePair(c, s[i + 1])) one = s.Substring(i++, 2); else { Kernel.Refuse("Uri.EscapeDataString of half a pair of surrogates", "Whole characters are escaped."); one = ""; } }
                foreach (byte x in Encoding.UTF8.GetBytes(one)) b.Append('%').Append("0123456789ABCDEF"[x >> 4]).Append("0123456789ABCDEF"[x & 15]);
            }
            return b.ToString();
        }
        public static int FromHex(char digit) { int v = Value(digit); if (v < 0) throw new ArgumentException(null, "digit"); return v; }
        public static string HexEscape(char character) { if (character > 255) throw new ArgumentOutOfRangeException("character", character, "character ('" + character + "') must be less than or equal to '\u00FF'."); return "%" + "0123456789ABCDEF"[character >> 4] + "0123456789ABCDEF"[character & 15]; }
        static int At(string s, int i) { return i + 2 < s.Length && s[i] == '%' && Value(s[i + 1]) >= 0 && Value(s[i + 2]) >= 0 ? Value(s[i + 1]) * 16 + Value(s[i + 2]) : -1; }
        public static string UnescapeDataString(string stringToUnescape)
        {
            Kernel.Need(stringToUnescape, "stringToUnescape"); var b = new StringBuilder(); string s = stringToUnescape;
            for (int i = 0; i < s.Length; )
            {
                int x = At(s, i); if (x < 0) { b.Append(s[i++]); continue; }
                int n = x < 128 ? 1 : x >= 0xC2 && x < 0xE0 ? 2 : x >= 0xE0 && x < 0xF0 ? 3 : x >= 0xF0 && x < 0xF5 ? 4 : 0; string one = null;
                if (n > 0)
                {
                    var a = new byte[n]; bool good = true; for (int k = 0; k < n && good; k++) { int y = At(s, i + 3 * k); good = y >= 0 && (k == 0 || (y & 0xC0) == 0x80); if (good) a[k] = (byte)y; }
                    if (good && n == 3) good = !(a[0] == 0xE0 && a[1] < 0xA0) && !(a[0] == 0xED && a[1] > 0x9F);
                    if (good && n == 4) good = !(a[0] == 0xF0 && a[1] < 0x90) && !(a[0] == 0xF4 && a[1] > 0x8F);
                    if (good) one = Encoding.UTF8.GetString(a);
                }
                if (one == null) { b.Append(s, i, 3); i += 3; } else { b.Append(one); i += 3 * n; }
            }
            return b.ToString();
        }
    }
}
