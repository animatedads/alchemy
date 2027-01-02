// Regex.cs - the classes of System.Text.RegularExpressions (dev36).  The pattern is read and matched by src/CilRegex.cls.
// Measured: csharp136.cs, csharp138.cs on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using Alchemy;
namespace System.Text.RegularExpressions
{
    public delegate string MatchEvaluator(Match match);
    public class RegexMatchTimeoutException : TimeoutException
    {
        readonly string input = "", pattern = ""; readonly TimeSpan limit = new TimeSpan(-1);
        public RegexMatchTimeoutException() { }
        public RegexMatchTimeoutException(string message) : base(message) { }
        public RegexMatchTimeoutException(string message, Exception inner) : base(message, inner) { }
        public RegexMatchTimeoutException(string regexInput, string regexPattern, TimeSpan matchTimeout) : base("The Regex engine has timed out while trying to match a pattern to an input string. This can occur for many reasons, including very large inputs or excessive backtracking caused by nested quantifiers, back-references and other factors.") { input = regexInput; pattern = regexPattern; limit = matchTimeout; }
        public string Input { get { return input; } }
        public string Pattern { get { return pattern; } }
        public TimeSpan MatchTimeout { get { return limit; } }
    }
    public sealed class RegexParseException : ArgumentException
    {
        readonly int offset; readonly string what;
        internal RegexParseException(int offset, string what, string message) : base(message) { this.offset = offset; this.what = what; }
        public int Offset { get { return offset; } }
        static readonly string[] known = {
            "Too many | in (?()|).", "AlternationHasTooManyConditions", "Incomplete \\p{X} character escape.", "InvalidUnicodePropertyEscape", "Malformed \\p{X} character escape.", "MalformedUnicodePropertyEscape", "Unrecognized escape sequence", "UnrecognizedEscape",
            "Unrecognized control character.", "UnrecognizedControlCharacter", "Missing control character.", "MissingControlCharacter", "Insufficient or invalid hexadecimal digits.", "InsufficientOrInvalidHexDigits", "Quantifier and capture group numbers", "QuantifierOrCaptureGroupOutOfRange",
            "Reference to undefined group name", "UndefinedNamedReference", "Reference to undefined group number", "UndefinedNumberedReference", "Malformed \\k<", "MalformedNamedReference", "Illegal \\ at end", "UnescapedEndingBackslash", "Unterminated (?#", "UnterminatedComment", "Unrecognized grouping construct.", "InvalidGroupingConstruct",
            "Alternation conditions do not", "AlternationHasNamedCapture", "Alternation conditions cannot be comments.", "AlternationHasComment", "Conditional alternation is missing", "AlternationHasMalformedReference", "Conditional alternation refers", "AlternationHasUndefinedReference", "Invalid group name", "CaptureGroupNameInvalid", "Capture number cannot be zero.", "CaptureGroupOfZero",
            "Unterminated [] set.", "UnterminatedBracket", "A subtraction must be", "ExclusionGroupNotLast", "[x-y] range", "ReversedCharacterRange", "Cannot include class", "ShorthandClassInCharacterRange", "Not enough )'s.", "InsufficientClosingParentheses", "Illegal {x,y}", "ReversedQuantifierRange", "Nested quantifier", "NestedQuantifiersNotParenthesized", "Quantifier '", "QuantifierAfterNothing", "Too many )'s.", "InsufficientOpeningParentheses", "Unknown property", "UnrecognizedUnicodeProperty" };
        public RegexParseError Error { get { for (int i = 0; i < known.Length; i += 2) if (what.StartsWith(known[i], StringComparison.Ordinal)) return Enum.Parse<RegexParseError>(known[i + 1]); return RegexParseError.Unknown; } }
    }
    public class Capture
    {
        internal string text; internal int at, size;
        internal Capture(string text, int at, int size) { this.text = text; this.at = at; this.size = size; }
        public int Index { get { return at; } }
        public int Length { get { return size; } }
        public string Value { get { return text.Substring(at, size); } }
        public ReadOnlySpan<char> ValueSpan { get { return new ReadOnlySpan<char>(Value.ToCharArray()); } }
        public override string ToString() { return Value; }
    }
    public class CaptureCollection : IList<Capture>, IReadOnlyList<Capture>, IList
    {
        readonly Capture[] all; internal CaptureCollection(Capture[] a) { all = a; }
        public int Count { get { return all.Length; } } public bool IsReadOnly { get { return true; } } public bool IsSynchronized { get { return false; } } public object SyncRoot { get { return this; } } bool IList.IsFixedSize { get { return true; } }
        public Capture this[int i] { get { if (i < 0 || i >= all.Length) throw new ArgumentOutOfRangeException("i"); return all[i]; } }
        Capture IList<Capture>.this[int i] { get { return this[i]; } set { throw No(); } } object IList.this[int i] { get { return this[i]; } set { throw No(); } }
        internal static NotSupportedException No() { return new NotSupportedException("Collection is read-only."); }
        public IEnumerator GetEnumerator() { return all.GetEnumerator(); } IEnumerator<Capture> IEnumerable<Capture>.GetEnumerator() { for (int i = 0; i < all.Length; i++) yield return all[i]; }
        public void CopyTo(Array array, int arrayIndex) { Array.Copy(all, 0, array, arrayIndex, all.Length); } public void CopyTo(Capture[] array, int arrayIndex) { Array.Copy(all, 0, array, arrayIndex, all.Length); }
        int IList<Capture>.IndexOf(Capture item) { return Array.IndexOf(all, item); } bool ICollection<Capture>.Contains(Capture item) { return Array.IndexOf(all, item) >= 0; } int IList.IndexOf(object item) { return Array.IndexOf(all, item as Capture); } bool IList.Contains(object item) { return Array.IndexOf(all, item as Capture) >= 0; }
        void IList<Capture>.Insert(int i, Capture c) { throw No(); } void IList<Capture>.RemoveAt(int i) { throw No(); } void ICollection<Capture>.Add(Capture c) { throw No(); } void ICollection<Capture>.Clear() { throw No(); } bool ICollection<Capture>.Remove(Capture c) { throw No(); }
        int IList.Add(object o) { throw No(); } void IList.Clear() { throw No(); } void IList.Insert(int i, object o) { throw No(); } void IList.Remove(object o) { throw No(); } void IList.RemoveAt(int i) { throw No(); }
    }
    public class Group : Capture
    {
        readonly Capture[] parts; readonly string name; CaptureCollection all;
        internal static readonly Group None = new Group("", new Capture[0], "");
        internal Group(string text, Capture[] parts, string name) : base(text, parts.Length == 0 ? 0 : parts[parts.Length - 1].at, parts.Length == 0 ? 0 : parts[parts.Length - 1].size) { this.parts = parts; this.name = name; }
        public bool Success { get { return parts.Length > 0; } }
        public string Name { get { return name; } }
        public CaptureCollection Captures { get { if (all == null) { var p = parts; if (p.Length > 0) { p = (Capture[])p.Clone(); p[p.Length - 1] = this; } all = new CaptureCollection(p); } return all; } }
        public static Group Synchronized(Group inner) { Kernel.Need(inner, "inner"); return inner; }
    }
    public class GroupCollection : IList<Group>, IReadOnlyList<Group>, IList, IReadOnlyDictionary<string, Group>
    {
        readonly Group[] all; readonly Regex r; internal GroupCollection(Group[] a, Regex r) { all = a; this.r = r; }
        public int Count { get { return all.Length; } } public bool IsReadOnly { get { return true; } } public bool IsSynchronized { get { return false; } } public object SyncRoot { get { return this; } } bool IList.IsFixedSize { get { return true; } }
        public Group this[int groupnum] { get { int i = r == null ? (groupnum == 0 ? 0 : -1) : Array.IndexOf(r.numbers, groupnum); return i < 0 || i >= all.Length ? Group.None : all[i]; } }
        public Group this[string groupname] { get { Kernel.Need(groupname, "groupname"); int n = r == null ? -1 : r.GroupNumberFromName(groupname); return n < 0 ? Group.None : this[n]; } }
        Group At(int i) { if (i < 0 || i >= all.Length) throw new ArgumentOutOfRangeException("index"); return all[i]; }
        Group IList<Group>.this[int i] { get { return At(i); } set { throw CaptureCollection.No(); } } object IList.this[int i] { get { return At(i); } set { throw CaptureCollection.No(); } }
        // .NET goes through them by the number, not by the place: with (?<5>a) some are not found (measured)
        public IEnumerator GetEnumerator() { for (int i = 0; i < all.Length; i++) yield return this[i]; } IEnumerator<Group> IEnumerable<Group>.GetEnumerator() { for (int i = 0; i < all.Length; i++) yield return this[i]; }
        IEnumerator<KeyValuePair<string, Group>> IEnumerable<KeyValuePair<string, Group>>.GetEnumerator() { for (int i = 0; i < all.Length; i++) yield return new KeyValuePair<string, Group>(this[i].Name, this[i]); }
        public bool ContainsKey(string key) { Kernel.Need(key, "name"); return r != null && r.GroupNumberFromName(key) >= 0; }
        public bool TryGetValue(string key, out Group value) { value = this[key]; if (value == Group.None) { value = null; return false; } return true; }
        public IEnumerable<string> Keys { get { for (int i = 0; i < all.Length; i++) yield return this[i].Name; } } public IEnumerable<Group> Values { get { for (int i = 0; i < all.Length; i++) yield return this[i]; } }
        public void CopyTo(Array array, int arrayIndex) { Array.Copy(all, 0, array, arrayIndex, all.Length); } public void CopyTo(Group[] array, int arrayIndex) { Array.Copy(all, 0, array, arrayIndex, all.Length); }
        int IList<Group>.IndexOf(Group item) { return Array.IndexOf(all, item); } bool ICollection<Group>.Contains(Group item) { return Array.IndexOf(all, item) >= 0; } int IList.IndexOf(object item) { return Array.IndexOf(all, item as Group); } bool IList.Contains(object item) { return Array.IndexOf(all, item as Group) >= 0; }
        void IList<Group>.Insert(int i, Group c) { throw CaptureCollection.No(); } void IList<Group>.RemoveAt(int i) { throw CaptureCollection.No(); } void ICollection<Group>.Add(Group c) { throw CaptureCollection.No(); } void ICollection<Group>.Clear() { throw CaptureCollection.No(); } bool ICollection<Group>.Remove(Group c) { throw CaptureCollection.No(); }
        int IList.Add(object o) { throw CaptureCollection.No(); } void IList.Clear() { throw CaptureCollection.No(); } void IList.Insert(int i, object o) { throw CaptureCollection.No(); } void IList.Remove(object o) { throw CaptureCollection.No(); } void IList.RemoveAt(int i) { throw CaptureCollection.No(); }
    }
    public class Match : Group
    {
        static readonly Match empty = new Match(null, "", 0, 0, "", new Capture[0], null);
        readonly Regex r; readonly string part; readonly int shift, next; readonly int[] found; GroupCollection groups;
        internal Match(Regex r, string text, int shift, int next, string part, Capture[] whole, int[] found) : base(text, whole, "0") { this.r = r; this.part = part; this.shift = shift; this.next = next; this.found = found; }
        public static Match Empty { get { return empty; } }
        public static Match Synchronized(Match inner) { Kernel.Need(inner, "inner"); return inner; }
        public virtual GroupCollection Groups
        {
            get
            {
                if (groups != null) return groups; if (r == null) return groups = new GroupCollection(new Group[] { this }, null);
                var a = new Group[r.numbers.Length]; a[0] = this; int p = 3; for (int i = 1; i < a.Length; i++) { int n = found[p++]; var c = new Capture[n]; for (int k = 0; k < n; k++) { c[k] = new Capture(text, found[p] + shift, found[p + 1]); p += 2; } a[i] = new Group(text, c, r.names[i]); }
                return groups = new GroupCollection(a, r);
            }
        }
        public Match NextMatch() { return r == null ? this : r.Find(text, part, shift, next, size); }
        public virtual string Result(string replacement) { Kernel.Need(replacement, "replacement"); if (r == null) throw new NotSupportedException("Result cannot be called on a failed Match."); var b = new StringBuilder(); r.Put(b, r.Parts(replacement), this); return b.ToString(); }
    }
    public class MatchCollection : IList<Match>, IReadOnlyList<Match>, IList
    {
        readonly List<Match> all = new List<Match>(); Match next; internal MatchCollection(Match first) { next = first; }
        // found one after another, as they are asked for
        bool Have(int i) { while (all.Count <= i && next.Success) { all.Add(next); next = next.NextMatch(); } return i < all.Count; }
        public int Count { get { Have(int.MaxValue); return all.Count; } } public bool IsReadOnly { get { return true; } } public bool IsSynchronized { get { return false; } } public object SyncRoot { get { return this; } } bool IList.IsFixedSize { get { return true; } }
        public virtual Match this[int i] { get { if (i < 0 || !Have(i)) throw new ArgumentOutOfRangeException("i"); return all[i]; } }
        Match IList<Match>.this[int i] { get { return this[i]; } set { throw CaptureCollection.No(); } } object IList.this[int i] { get { return this[i]; } set { throw CaptureCollection.No(); } }
        IEnumerator<Match> Each() { for (int i = 0; Have(i); i++) yield return all[i]; }
        public IEnumerator GetEnumerator() { return Each(); } IEnumerator<Match> IEnumerable<Match>.GetEnumerator() { return Each(); }
        public void CopyTo(Array array, int arrayIndex) { int n = Count; for (int i = 0; i < n; i++) array.SetValue(all[i], arrayIndex + i); } public void CopyTo(Match[] array, int arrayIndex) { int n = Count; for (int i = 0; i < n; i++) array[arrayIndex + i] = all[i]; }
        int IList<Match>.IndexOf(Match item) { int n = Count; return all.IndexOf(item); } bool ICollection<Match>.Contains(Match item) { int n = Count; return all.Contains(item); } int IList.IndexOf(object item) { int n = Count; return all.IndexOf(item as Match); } bool IList.Contains(object item) { int n = Count; return all.Contains(item as Match); }
        void IList<Match>.Insert(int i, Match c) { throw CaptureCollection.No(); } void IList<Match>.RemoveAt(int i) { throw CaptureCollection.No(); } void ICollection<Match>.Add(Match c) { throw CaptureCollection.No(); } void ICollection<Match>.Clear() { throw CaptureCollection.No(); } bool ICollection<Match>.Remove(Match c) { throw CaptureCollection.No(); }
        int IList.Add(object o) { throw CaptureCollection.No(); } void IList.Clear() { throw CaptureCollection.No(); } void IList.Insert(int i, object o) { throw CaptureCollection.No(); } void IList.Remove(object o) { throw CaptureCollection.No(); } void IList.RemoveAt(int i) { throw CaptureCollection.No(); }
    }
    public readonly struct ValueMatch { readonly int i, n; internal ValueMatch(int i, int n) { this.i = i; this.n = n; } public int Index { get { return i; } } public int Length { get { return n; } } }
    public class Regex
    {
        public static readonly TimeSpan InfiniteMatchTimeout = new TimeSpan(-10000);
        static int cache = 15; public static int CacheSize { get { return cache; } set { if (value < 0) throw new ArgumentOutOfRangeException("value"); cache = value; } }
        readonly string pattern; readonly RegexOptions options; readonly TimeSpan limit; internal readonly int[] numbers; internal readonly string[] names;
        public Regex(string pattern) : this(pattern, RegexOptions.None, InfiniteMatchTimeout) { }
        public Regex(string pattern, RegexOptions options) : this(pattern, options, InfiniteMatchTimeout) { }
        public Regex(string pattern, RegexOptions options, TimeSpan matchTimeout)
        {
            Kernel.Need(pattern, "pattern"); int o = (int)options; if (o < 0 || o > 2047 || (o & 128) != 0) throw new ArgumentOutOfRangeException("options");
            if ((o & 256) != 0 && (o & ~(256 | 1 | 2 | 8 | 512)) != 0) throw new ArgumentOutOfRangeException("options"); if ((o & 1024) != 0) { if ((o & (64 | 256)) != 0) throw new ArgumentOutOfRangeException("options"); Kernel.Refuse("RegexOptions.NonBacktracking", "The matcher here goes back; its answers may be others."); }
            if (matchTimeout != InfiniteMatchTimeout && (matchTimeout.Ticks <= 0 || matchTimeout.Ticks > 21474836460000)) throw new ArgumentOutOfRangeException("matchTimeout");
            this.pattern = pattern; this.options = options; limit = matchTimeout; string t = Kernel.RegexMake(pattern, o & ~(8 | 512));
            if (t[0] == '!') { int i = t.IndexOf('\t'); string what = t.Substring(i + 1), at = t.Substring(1, i - 1); throw new RegexParseException(int.Parse(at), what, "Invalid pattern '" + pattern + "' at offset " + at + ". " + what); }
            int k = t.IndexOf('\t'); names = t.Substring(k + 1).Split(','); var p = t.Substring(0, k).Split(','); numbers = new int[p.Length]; for (int i = 0; i < p.Length; i++) numbers[i] = int.Parse(p[i]);
        }
        public RegexOptions Options { get { return options; } }
        public TimeSpan MatchTimeout { get { return limit; } }
        public bool RightToLeft { get { return (options & RegexOptions.RightToLeft) != 0; } }
        public override string ToString() { return pattern; }
        public string[] GetGroupNames() { return (string[])names.Clone(); }
        public int[] GetGroupNumbers() { return (int[])numbers.Clone(); }
        public string GroupNameFromNumber(int i) { int k = Array.IndexOf(numbers, i); return k < 0 ? "" : names[k]; }
        public int GroupNumberFromName(string name) { Kernel.Need(name, "name"); int k = Array.IndexOf(names, name); return k < 0 ? -1 : numbers[k]; }
        internal Match Find(string text, string part, int shift, int from, int previous)
        {
            var f = Kernel.RegexRun(pattern, (int)options & ~(8 | 512), part, from, previous, limit == InfiniteMatchTimeout ? 0 : (int)Math.Max(1, Math.Min(limit.TotalMilliseconds, 90000))); if (f == null) return RegularExpressions.Match.Empty;
            if (f.Length == 0) throw new RegexMatchTimeoutException(part, pattern, limit);   // the time here is not that of .NET: 1000 steps back are a millisecond
            return new Match(this, text, shift, RightToLeft ? f[1] : f[1] + f[2], part, new[] { new Capture(text, f[1] + shift, f[2]) }, f);
        }
        static void Start(string input, int startat) { if (startat < 0 || startat > input.Length) throw new ArgumentOutOfRangeException("startat", "Start index cannot be less than 0 or greater than input length."); }
        int Begin(string s) { return RightToLeft ? s.Length : 0; }
        public Match Match(string input) { Kernel.Need(input, "input"); return Find(input, input, 0, Begin(input), -1); }
        public Match Match(string input, int startat) { Kernel.Need(input, "input"); Start(input, startat); return Find(input, input, 0, startat, -1); }
        public Match Match(string input, int beginning, int length)
        {
            Kernel.Need(input, "input"); if (beginning < 0 || beginning > input.Length) throw new ArgumentOutOfRangeException("beginning", "Start index cannot be less than 0 or greater than input length."); if (length < 0 || length > input.Length - beginning) throw new ArgumentOutOfRangeException("length", "Length cannot be less than 0 or exceed input length.");
            string p = input.Substring(beginning, length); return Find(input, p, beginning, Begin(p), -1);
        }
        public bool IsMatch(string input) { return Match(input).Success; }
        public bool IsMatch(string input, int startat) { return Match(input, startat).Success; }
        public bool IsMatch(ReadOnlySpan<char> input) { return Match(input.ToString()).Success; }
        public MatchCollection Matches(string input) { return new MatchCollection(Match(input)); }
        public MatchCollection Matches(string input, int startat) { return new MatchCollection(Match(input, startat)); }
        public int Count(string input) { return Matches(input).Count; }
        public int Count(ReadOnlySpan<char> input) { return Matches(input.ToString()).Count; }
        public ValueMatchEnumerator EnumerateMatches(ReadOnlySpan<char> input) { return new ValueMatchEnumerator(Match(input.ToString())); }
        public ref struct ValueMatchEnumerator { Match m; bool begun; internal ValueMatchEnumerator(Match m) { this.m = m; begun = false; } public readonly ValueMatchEnumerator GetEnumerator() { return this; } public bool MoveNext() { if (begun) m = m.NextMatch(); begun = true; return m.Success; } public readonly ValueMatch Current { get { return new ValueMatch(m.Index, m.Length); } } }
        // a replacement as its parts: a text, or a number (as an int) of a group; -1 before, -2 behind, -3 the last group, -4 the whole input
        internal List<object> Parts(string s)
        {
            var l = new List<object>(); var b = new StringBuilder(); int i = 0;
            while (i < s.Length)
            {
                char c = s[i++]; if (c != '$' || i == s.Length) { b.Append(c); continue; }
                int p = i, n = int.MinValue; bool angled = false; c = s[p]; if (c == '{' && p + 1 < s.Length) { angled = true; p++; c = s[p]; }
                if (c >= '0' && c <= '9')
                {
                    if (!angled && (options & RegexOptions.ECMAScript) != 0) { long v = c - '0'; p++; int best = -1, end = p; if (Array.IndexOf(numbers, (int)v) >= 0) best = (int)v; while (p < s.Length && s[p] >= '0' && s[p] <= '9' && v < 100000000) { v = v * 10 + s[p++] - '0'; if (Array.IndexOf(numbers, (int)v) >= 0) { best = (int)v; end = p; } } if (best >= 0) { n = best; p = end; } }
                    else { long v = 0; while (p < s.Length && s[p] >= '0' && s[p] <= '9') { v = v * 10 + s[p++] - '0'; if (v > int.MaxValue) throw new RegexParseException(p, "Quantifier and capture group numbers", "Invalid pattern '" + s + "' at offset " + p + ". Quantifier and capture group numbers must be less than or equal to Int32.MaxValue."); } if ((!angled || p < s.Length && s[p++] == '}') && Array.IndexOf(numbers, (int)v) >= 0) n = (int)v; }
                }
                else if (angled && Word(c)) { int q = p; while (p < s.Length && Word(s[p])) p++; if (p < s.Length && s[p] == '}') { int k = Array.IndexOf(names, s.Substring(q, p - q)); if (k >= 0) n = numbers[k]; p++; } }
                else if (!angled) { p++; if (c == '$') { b.Append('$'); i = p; continue; } n = c == '&' ? 0 : c == '`' ? -1 : c == '\'' ? -2 : c == '+' ? -3 : c == '_' ? -4 : n; }
                if (n == int.MinValue) { b.Append('$'); continue; }
                if (b.Length > 0) { l.Add(b.ToString()); b.Clear(); } l.Add(n); i = p;
            }
            if (b.Length > 0) l.Add(b.ToString()); return l;
        }
        static bool Word(char c) { var k = char.GetUnicodeCategory(c); return (int)k < 5 || k == UnicodeCategory.NonSpacingMark || k == UnicodeCategory.DecimalDigitNumber || k == UnicodeCategory.ConnectorPunctuation || c == '\u200D' || c == '\u200C'; }
        internal void Put(StringBuilder b, List<object> parts, Match m)
        {
            foreach (object o in parts)
            {
                var s = o as string; if (s != null) { b.Append(s); continue; } int n = (int)o;
                if (n == -1) b.Append(m.text.Substring(0, m.at)); else if (n == -2) b.Append(m.text.Substring(m.at + m.size)); else if (n == -4) b.Append(m.text); else if (n == -3) b.Append(m.Groups[numbers[numbers.Length - 1]].Value); else b.Append(n == 0 ? m.Value : m.Groups[n].Value);
            }
        }
        string Change(string input, int count, int startat, Action<StringBuilder, Match> put)
        {
            if (count < -1) throw new ArgumentOutOfRangeException("count", "Count cannot be less than -1."); Start(input, startat); if (count == 0) return input;
            var m = Match(input, startat); if (!m.Success) return input; var b = new StringBuilder();
            if (!RightToLeft) { int at = 0; do { b.Append(input, at, m.at - at); at = m.at + m.size; put(b, m); m = m.NextMatch(); } while (m.Success && --count != 0); b.Append(input, at, input.Length - at); return b.ToString(); }
            var l = new List<string>(); int end = input.Length; do { l.Add(input.Substring(m.at + m.size, end - m.at - m.size)); end = m.at; var one = new StringBuilder(); put(one, m); l.Add(one.ToString()); m = m.NextMatch(); } while (m.Success && --count != 0);
            b.Append(input, 0, end); for (int i = l.Count - 1; i >= 0; i--) b.Append(l[i]); return b.ToString();
        }
        public string Replace(string input, string replacement) { return Replace(input, replacement, -1, input == null ? 0 : Begin(input)); }
        public string Replace(string input, string replacement, int count) { return Replace(input, replacement, count, input == null ? 0 : Begin(input)); }
        public string Replace(string input, string replacement, int count, int startat) { Kernel.Need(input, "input"); Kernel.Need(replacement, "replacement"); var p = Parts(replacement); return Change(input, count, startat, (b, m) => Put(b, p, m)); }
        public string Replace(string input, MatchEvaluator evaluator) { return Replace(input, evaluator, -1, input == null ? 0 : Begin(input)); }
        public string Replace(string input, MatchEvaluator evaluator, int count) { return Replace(input, evaluator, count, input == null ? 0 : Begin(input)); }
        public string Replace(string input, MatchEvaluator evaluator, int count, int startat) { Kernel.Need(input, "input"); Kernel.Need(evaluator, "evaluator"); return Change(input, count, startat, (b, m) => b.Append(evaluator(m))); }
        public string[] Split(string input) { Kernel.Need(input, "input"); return Split(input, 0, Begin(input)); }
        public string[] Split(string input, int count) { Kernel.Need(input, "input"); return Split(input, count, Begin(input)); }
        public string[] Split(string input, int count, int startat)
        {
            Kernel.Need(input, "input"); if (count < 0) throw new ArgumentOutOfRangeException("count", "Count cannot be less than -1."); Start(input, startat); if (count == 1) return new[] { input }; count--;
            var m = Match(input, startat); if (!m.Success) return new[] { input }; var l = new List<string>(); int at = RightToLeft ? input.Length : 0;
            do
            {
                if (RightToLeft) { l.Add(input.Substring(m.at + m.size, at - m.at - m.size)); at = m.at; } else { l.Add(input.Substring(at, m.at - at)); at = m.at + m.size; }
                var g = m.Groups; for (int i = 1; i < g.Count; i++) { var x = g[numbers[i]]; if (x.Success) l.Add(x.Value); }
                if (--count == 0) break; m = m.NextMatch();
            } while (m.Success);
            l.Add(RightToLeft ? input.Substring(0, at) : input.Substring(at)); if (RightToLeft) l.Reverse(); return l.ToArray();
        }
        public static bool IsMatch(string input, string pattern) { return new Regex(pattern).IsMatch(input); }
        public static bool IsMatch(string input, string pattern, RegexOptions options) { return new Regex(pattern, options).IsMatch(input); }
        public static bool IsMatch(string input, string pattern, RegexOptions options, TimeSpan matchTimeout) { return new Regex(pattern, options, matchTimeout).IsMatch(input); }
        public static Match Match(string input, string pattern) { return new Regex(pattern).Match(input); }
        public static Match Match(string input, string pattern, RegexOptions options) { return new Regex(pattern, options).Match(input); }
        public static Match Match(string input, string pattern, RegexOptions options, TimeSpan matchTimeout) { return new Regex(pattern, options, matchTimeout).Match(input); }
        public static MatchCollection Matches(string input, string pattern) { return new Regex(pattern).Matches(input); }
        public static MatchCollection Matches(string input, string pattern, RegexOptions options) { return new Regex(pattern, options).Matches(input); }
        public static MatchCollection Matches(string input, string pattern, RegexOptions options, TimeSpan matchTimeout) { return new Regex(pattern, options, matchTimeout).Matches(input); }
        public static int Count(string input, string pattern) { return new Regex(pattern).Count(input); }
        public static int Count(string input, string pattern, RegexOptions options) { return new Regex(pattern, options).Count(input); }
        public static ValueMatchEnumerator EnumerateMatches(ReadOnlySpan<char> input, string pattern) { return new Regex(pattern).EnumerateMatches(input); }
        public static ValueMatchEnumerator EnumerateMatches(ReadOnlySpan<char> input, string pattern, RegexOptions options) { return new Regex(pattern, options).EnumerateMatches(input); }
        public static string Replace(string input, string pattern, string replacement) { return new Regex(pattern).Replace(input, replacement); }
        public static string Replace(string input, string pattern, string replacement, RegexOptions options) { return new Regex(pattern, options).Replace(input, replacement); }
        public static string Replace(string input, string pattern, string replacement, RegexOptions options, TimeSpan matchTimeout) { return new Regex(pattern, options, matchTimeout).Replace(input, replacement); }
        public static string Replace(string input, string pattern, MatchEvaluator evaluator) { return new Regex(pattern).Replace(input, evaluator); }
        public static string Replace(string input, string pattern, MatchEvaluator evaluator, RegexOptions options) { return new Regex(pattern, options).Replace(input, evaluator); }
        public static string[] Split(string input, string pattern) { return new Regex(pattern).Split(input); }
        public static string[] Split(string input, string pattern, RegexOptions options) { return new Regex(pattern, options).Split(input); }
        public static string Escape(string str)
        {
            Kernel.Need(str, "str"); var b = new StringBuilder();
            foreach (char c in str) { int i = "\n\r\t\f".IndexOf(c); if (i >= 0) b.Append('\\').Append("nrtf"[i]); else { if ("\\*+?|{[()^$. #".IndexOf(c) >= 0) b.Append('\\'); b.Append(c); } }
            return b.ToString();
        }
        public static string Unescape(string str)
        {
            Kernel.Need(str, "str"); int i = str.IndexOf('\\'); if (i < 0) return str; if (i == str.Length - 1) return str.Substring(0, i);
            var b = new StringBuilder(); i = 0;
            while (i < str.Length)
            {
                char c = str[i++]; if (c != '\\') { b.Append(c); continue; } if (i == str.Length) break;
                int from = i; c = str[i]; int n = c == 'x' ? 2 : c == 'u' ? 4 : 0, v = 0;
                if (c >= '0' && c <= '7') { for (int k = 0; k < 3 && i < str.Length && str[i] >= '0' && str[i] <= '7'; k++) v = v * 8 + str[i++] - '0'; b.Append((char)(v & 255)); continue; }
                i++;
                if (n > 0) { int k = 0; if (i + n <= str.Length) for (; k < n; k++) { int h = "0123456789ABCDEF".IndexOf(char.ToUpperInvariant(str[i++])); if (h < 0) break; v = v * 16 + h; } if (k < n) throw Bad(str, i, "Insufficient or invalid hexadecimal digits."); b.Append((char)v); continue; }
                if (c == 'c') { if (i == str.Length) throw Bad(str, i, "Missing control character."); char d = char.ToUpperInvariant(str[i++]); if (d < '@' || d > '_') throw Bad(str, i, "Unrecognized control character."); b.Append((char)(d - '@')); continue; }
                int e = "abefnrtv".IndexOf(c); if (e >= 0) b.Append("\a\b\u001b\f\n\r\t\v"[e]); else if (Word(c)) throw Bad(str, i, "Unrecognized escape sequence \\" + c + "."); else b.Append(c);
            }
            return b.ToString();
        }
        static RegexParseException Bad(string s, int at, string what) { return new RegexParseException(at, what, "Invalid pattern '" + s + "' at offset " + at + ". " + what); }
    }
}
