/* Judge.cs -- what is legal C#, said by Microsoft's own compiler (Roslyn).
 * Architecture: Tom Dyer (check what is legal; keep the rules in ooRexx).
 * Code: Claude (Opus 5.6), 2026-12-24.
 *
 * This class decides nothing about repairs. It parses and binds a text and
 * reports facts; every rule that uses them is in the .cls files.
 *
 * SAFETY. The text is parsed and bound, never emitted: no assembly exists, so
 * nothing can be loaded or run. No analyzer and no source generator is given
 * to the compilation. References are read as metadata only.
 *
 * Every answer is text: records end with \x1e, fields with \x1f. Positions
 * are UTF-16 units from 0, as Roslyn counts them.
 */
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Alchemy.OoRexx;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.CSharp.Syntax;

namespace Slam.CSharp;

public sealed unsafe class CSharpJudge
{
    /* called once from ooRexx; the argument is the folder of reference assemblies */
    [UnmanagedCallersOnly]
    public static ulong Boot(byte* utf8)
    {
        try
        {
            var folder = Marshal.PtrToStringUTF8((nint)utf8);
            ClrObjectRegistry.Install();
            return ClrObjectRegistry.Register(new CSharpJudge(folder));
        }
        catch (Exception e) { Console.Error.WriteLine("SLAM C# judge: " + e.Message); return 0; }
    }

    const string Implicit = "global using System; global using System.Collections.Generic; global using System.IO; global using System.Linq; global using System.Net.Http; global using System.Threading; global using System.Threading.Tasks;";

    sealed record View(CSharpCompilation Compilation, SyntaxTree Tree, SemanticModel Model);

    readonly List<MetadataReference> references = new();
    readonly Dictionary<long, View> views = new();
    readonly Queue<long> order = new();
    readonly object gate = new();
    long next;

    CSharpJudge(string folder)
    {
        foreach (var f in Directory.GetFiles(folder, "*.dll").OrderBy(f => f, StringComparer.Ordinal))
            references.Add(MetadataReference.CreateFromFile(f));
        if (references.Count == 0) throw new InvalidOperationException("no reference assemblies in " + folder);
    }

    const char F = '\x1f', R = '\x1e';
    static string Clean(string s) => s.Replace(F, ' ').Replace(R, ' ');
    static StringBuilder Row(StringBuilder b, params object[] fields)
    {
        for (var i = 0; i < fields.Length; i++) { if (i > 0) b.Append(F); b.Append(Clean(Convert.ToString(fields[i], System.Globalization.CultureInfo.InvariantCulture) ?? "")); }
        return b.Append(R);
    }

    public string JudgeVersion() => typeof(CSharpCompilation).Assembly.GetName().Version + "|" + Environment.Version;

    /* first record: ticket, syntax errors; then: severity id start end message */
    public string JudgeText(string text, string language, string implicitUsings)
    {
        if (!LanguageVersionFacts.TryParse(language, out var version)) return "BAD" + F + "unknown C# version " + language + R;
        var options = new CSharpParseOptions(version, DocumentationMode.None).WithFeatures(new[] { new KeyValuePair<string, string>("FileBasedProgram", "true") });
        var tree = CSharpSyntaxTree.ParseText(text, options, "Snippet.cs", Encoding.UTF8);
        var trees = new List<SyntaxTree> { tree };
        if (implicitUsings == "1") trees.Add(CSharpSyntaxTree.ParseText(Implicit, options.WithLanguageVersion(LanguageVersion.Latest), "Implicit.cs", Encoding.UTF8));
        var root = tree.GetRoot();
        var top = root is CompilationUnitSyntax u && u.Members.OfType<GlobalStatementSyntax>().Any();
        var c = CSharpCompilation.Create("SlamJudged", trees, references, new CSharpCompilationOptions(
            top ? OutputKind.ConsoleApplication : OutputKind.DynamicallyLinkedLibrary, allowUnsafe: true,
            nullableContextOptions: NullableContextOptions.Disable, concurrentBuild: true));
        var model = c.GetSemanticModel(tree);
        long id;
        lock (gate)
        {
            id = ++next; views[id] = new View(c, tree, model); order.Enqueue(id);
            while (order.Count > 24) views.Remove(order.Dequeue());
        }
        var syntax = tree.GetDiagnostics().Where(d => d.Severity == DiagnosticSeverity.Error).ToList();
        var all = syntax.Count > 0 ? syntax : c.GetDiagnostics().Where(d => d.Location.SourceTree == tree && d.Severity >= DiagnosticSeverity.Warning).ToList();
        var b = new StringBuilder();
        Row(b, id, syntax.Count, top ? 1 : 0);
        foreach (var d in all.OrderBy(d => d.Location.SourceSpan.Start))
            Row(b, d.Severity == DiagnosticSeverity.Error ? "E" : "W", d.Id, d.Location.SourceSpan.Start, d.Location.SourceSpan.End, d.GetMessage(System.Globalization.CultureInfo.InvariantCulture));
        return b.ToString();
    }

    /* the caller asks before leaning on an older view, and judges again if it is gone */
    public string JudgeHolds(string ticket) { lock (gate) return views.ContainsKey(long.Parse(ticket)) ? "1" : "0"; }
    View At(string ticket) { lock (gate) return views.TryGetValue(long.Parse(ticket), out var v) ? v : throw new InvalidOperationException("that view is no longer held"); }

    static readonly SymbolDisplayFormat Short = SymbolDisplayFormat.MinimallyQualifiedFormat;
    static string Name(ITypeSymbol t) => t is null ? "" : t.TypeKind == TypeKind.Error ? "?" : t.ToDisplayString(Short);

    /* what sort of thing a type is, for names other languages use */
    static string Kind(ITypeSymbol t)
    {
        if (t is null) return "";
        if (t.TypeKind == TypeKind.Error) return "unknown";
        if (t.SpecialType == SpecialType.System_String) return "string";
        if (t is IArrayTypeSymbol) return "array";
        if (t.TypeKind == TypeKind.Dynamic) return "dynamic";
        bool Is(string n) => t.OriginalDefinition.ToDisplayString() == n || t.AllInterfaces.Any(i => i.OriginalDefinition.ToDisplayString() == n);
        if (t.ToDisplayString() == "System.Text.StringBuilder") return "builder";
        if (Is("System.Collections.Generic.IDictionary<TKey, TValue>") || Is("System.Collections.Generic.IReadOnlyDictionary<TKey, TValue>")) return "map";
        if (Is("System.Collections.Generic.IList<T>") || Is("System.Collections.Generic.IReadOnlyList<T>")) return "list";
        if (Is("System.Collections.Generic.ICollection<T>") || Is("System.Collections.Generic.IReadOnlyCollection<T>")) return "collection";
        if (Is("System.Collections.Generic.IEnumerable<T>")) return "sequence";
        if (t.SpecialType == SpecialType.System_Boolean) return "bool";
        if (Whole(t)) return "whole";
        if (t.SpecialType is SpecialType.System_Single or SpecialType.System_Double or SpecialType.System_Decimal) return "real";
        return "other";
    }
    static bool Whole(ITypeSymbol t) => t is not null && t.SpecialType is SpecialType.System_SByte or SpecialType.System_Byte or SpecialType.System_Int16 or SpecialType.System_UInt16 or SpecialType.System_Int32 or SpecialType.System_UInt32 or SpecialType.System_Int64 or SpecialType.System_UInt64 or SpecialType.System_Char;

    /* the member access round a name: receiver kind, receiver type, static or
       not, receiver span, whether it is called; then one record a member:
       name, METHOD|PROPERTY|FIELD|TYPE..., smallest number of arguments */
    public string JudgeMembers(string ticket, string at)
    {
        var v = At(ticket); var p = int.Parse(at);
        var token = v.Tree.GetRoot().FindToken(p);
        var b = new StringBuilder();
        ExpressionSyntax owner = null; SyntaxNode name = token.Parent;
        while (name?.Parent is not null && name is not SimpleNameSyntax) name = name.Parent;
        if (name?.Parent is MemberAccessExpressionSyntax m && m.Name == name) owner = m.Expression;
        else if (name?.Parent is MemberBindingExpressionSyntax mb) owner = mb.Ancestors().OfType<ConditionalAccessExpressionSyntax>().FirstOrDefault()?.Expression;
        var called = name?.Parent?.Parent is InvocationExpressionSyntax or null || name?.Parent is InvocationExpressionSyntax;
        if (owner is null)
        {
            Row(b, "none", "", 0, 0, 0, called ? 1 : 0);
            foreach (var s in v.Model.LookupSymbols(p).Take(4000)) Member(b, s);
            return b.ToString();
        }
        var info = v.Model.GetSymbolInfo(owner).Symbol;
        var isType = info is INamedTypeSymbol or ITypeParameterSymbol;
        var type = isType ? (ITypeSymbol)info : v.Model.GetTypeInfo(owner).Type;
        Row(b, info is INamespaceSymbol ? "namespace" : Kind(type), info is INamespaceSymbol n ? n.ToDisplayString() : Name(type), isType ? 1 : 0, owner.Span.Start, owner.Span.End, called ? 1 : 0);
        if (info is INamespaceSymbol ns) foreach (var s in ns.GetMembers()) Member(b, s);
        else if (type is not null && type.TypeKind != TypeKind.Error)
            foreach (var s in v.Model.LookupSymbols(p, type, null, true)) if (s.IsStatic == isType || s is INamedTypeSymbol || s is IMethodSymbol { MethodKind: MethodKind.ReducedExtension }) Member(b, s);
        return b.ToString();
    }
    static void Member(StringBuilder b, ISymbol s)
    {
        var least = s is IMethodSymbol m ? m.Parameters.Count(x => !x.IsOptional && !x.IsParams) : 0;
        var kind = s is ILocalSymbol or IParameterSymbol ? "LOCAL" : s.Kind.ToString().ToUpperInvariant();
        Row(b, s.Name, kind, least, s is IMethodSymbol { MethodKind: MethodKind.ReducedExtension } ? "ext" : "");
    }

    /* the type of the expression that fills a span: kind, type, converted type */
    public string JudgeExpression(string ticket, string start, string end)
    {
        var v = At(ticket); var s = int.Parse(start); var e = int.Parse(end);
        var node = v.Tree.GetRoot().FindNode(Microsoft.CodeAnalysis.Text.TextSpan.FromBounds(s, e), false, true);
        while (node is not null and not ExpressionSyntax) node = node.Parent;
        var b = new StringBuilder();
        if (node is null) return Row(b, "", "", "", 0, 0).ToString();
        var t = v.Model.GetTypeInfo(node);
        return Row(b, Kind(t.Type), Name(t.Type), Name(t.ConvertedType), node.Span.Start, node.Span.End).ToString();
    }

    /* every public type of the reference assemblies: name, namespace, arity */
    public string JudgeTypes()
    {
        var c = CSharpCompilation.Create("Index", null, references);
        var b = new StringBuilder();
        void Walk(INamespaceSymbol n)
        {
            foreach (var t in n.GetTypeMembers()) if (t.DeclaredAccessibility == Accessibility.Public) Row(b, t.Name, n.ToDisplayString(), t.Arity);
            foreach (var k in n.GetNamespaceMembers()) Walk(k);
        }
        Walk(c.GlobalNamespace);
        return b.ToString();
    }

    static ExpressionSyntax Bare(ExpressionSyntax e) { while (e is ParenthesizedExpressionSyntax p) e = p.Expression; return e; }

    /* a local set once: what its first value really is */
    (ITypeSymbol type, bool exact) Held(View v, ExpressionSyntax e)
    {
        if (e is not IdentifierNameSyntax id || v.Model.GetSymbolInfo(id).Symbol is not ILocalSymbol local) return (null, false);
        if (local.DeclaringSyntaxReferences.FirstOrDefault()?.GetSyntax() is not VariableDeclaratorSyntax d || d.Initializer is null) return (null, false);
        var body = d.Ancestors().FirstOrDefault(a => a is BaseMethodDeclarationSyntax or AccessorDeclarationSyntax or CompilationUnitSyntax);
        foreach (var x in body.DescendantNodes().OfType<IdentifierNameSyntax>().Where(x => x.Identifier.ValueText == local.Name && SymbolEqualityComparer.Default.Equals(v.Model.GetSymbolInfo(x).Symbol, local)))
        {
            if (x.Parent is AssignmentExpressionSyntax a && a.Left == x) return (null, false);
            if (x.Parent is PostfixUnaryExpressionSyntax or PrefixUnaryExpressionSyntax { OperatorToken.RawKind: (int)SyntaxKind.PlusPlusToken or (int)SyntaxKind.MinusMinusToken }) return (null, false);
            if (x.Parent is ArgumentSyntax { RefKindKeyword.RawKind: not (int)SyntaxKind.None }) return (null, false);
        }
        var value = Bare(d.Initializer.Value);
        var t = v.Model.GetTypeInfo(value).Type;
        return (t, value is ObjectCreationExpressionSyntax or LiteralExpressionSyntax or ArrayCreationExpressionSyntax || t is { IsValueType: true } || t is { IsSealed: true });
    }

    /* facts about code that compiles, one record each:
       CAST  start end innerStart innerEnd bracketed target source kindTarget kindSource innerKind method conversion held heldExact parent sealedInterface
       BIN   start end op leftStart leftEnd rightStart rightEnd leftType rightType leftKind rightKind context
       INDEX start end ownerStart ownerEnd index kind
       CALL  start end ownerStart ownerEnd method generic elementType
       DECL  start end name kind parameters static returns override */
    public string JudgeFacts(string ticket)
    {
        var v = At(ticket); var b = new StringBuilder(); var m = v.Model;
        foreach (var node in v.Tree.GetRoot().DescendantNodes())
            switch (node)
            {
                case CastExpressionSyntax c:
                    {
                        var e = Bare(c.Expression); var to = m.GetTypeInfo(c.Type).Type; var from = m.GetTypeInfo(e).Type;
                        var method = e is InvocationExpressionSyntax inv ? m.GetSymbolInfo(inv).Symbol?.OriginalDefinition.ContainingType?.ToDisplayString() + "." + m.GetSymbolInfo(inv).Symbol?.Name : "";
                        var conv = v.Compilation.ClassifyConversion(from ?? v.Compilation.ObjectType, to);
                        var (held, exact) = Held(v, e);
                        var never = false;
                        if (held is not null && held.TypeKind != TypeKind.Error && to.TypeKind != TypeKind.Error && conv.IsExplicit && !conv.IsNumeric && !conv.IsUserDefined)
                        {
                            var h = v.Compilation.ClassifyConversion(held, to);
                            never = !h.Exists || (held.IsValueType && !SymbolEqualityComparer.Default.Equals(held, to) && !h.IsBoxing && !(to is INamedTypeSymbol { OriginalDefinition.SpecialType: SpecialType.System_Nullable_T } nt && SymbolEqualityComparer.Default.Equals(nt.TypeArguments[0], held)))
                                || (exact && !h.IsIdentity && !h.IsImplicit);
                        }
                        if (e is ObjectCreationExpressionSyntax && from is not null && conv.IsExplicit && conv.IsReference) { never = true; held = from; }
                        Row(b, "CAST", c.Span.Start, c.Span.End, c.Expression.Span.Start, c.Expression.Span.End, c.Expression is ParenthesizedExpressionSyntax ? 1 : 0, Name(to), Name(from), Kind(to), Kind(from), e.Kind(), method, conv.IsNumeric ? "numeric" : conv.IsReference ? "reference" : conv.IsUnboxing ? "unboxing" : "other", never ? Name(held) : "", held is { IsValueType: true } ? 1 : 0, c.Parent?.Kind(), v.Compilation.IsSequence(from) ? 1 : 0);
                        break;
                    }
                case BinaryExpressionSyntax x when x.Kind() is SyntaxKind.EqualsExpression or SyntaxKind.NotEqualsExpression or SyntaxKind.DivideExpression or SyntaxKind.LessThanOrEqualExpression:
                    {
                        var l = m.GetTypeInfo(x.Left); var r = m.GetTypeInfo(x.Right); var up = x.Parent;
                        while (up is ParenthesizedExpressionSyntax) up = up.Parent;
                        Row(b, "BIN", x.Span.Start, x.Span.End, x.OperatorToken.Text, x.Left.Span.Start, x.Left.Span.End, x.Right.Span.Start, x.Right.Span.End, Name(l.Type), Name(r.Type), Kind(l.Type), Kind(r.Type), Name(m.GetTypeInfo(x).ConvertedType), up?.Kind(), up is CastExpressionSyntax ce ? Name(m.GetTypeInfo(ce.Type).Type) : "");
                        break;
                    }
                case ElementAccessExpressionSyntax i when i.ArgumentList.Arguments.Count == 1:
                    Row(b, "INDEX", i.ArgumentList.Arguments[0].Span.Start, i.ArgumentList.Arguments[0].Span.End, i.Expression.Span.Start, i.Expression.Span.End, i.ArgumentList.Arguments[0].ToString(), Kind(m.GetTypeInfo(i.Expression).Type));
                    break;
                case InvocationExpressionSyntax { Expression: MemberAccessExpressionSyntax ma } call when m.GetSymbolInfo(call).Symbol is IMethodSymbol s:
                    if (s.Name == "Cast" && s.TypeArguments.Length == 1)
                        Row(b, "CALL", call.Span.Start, call.Span.End, ma.Expression.Span.Start, ma.Expression.Span.End, "Cast", Name(s.TypeArguments[0]), Element(m.GetTypeInfo(ma.Expression).Type), s.TypeArguments[0].IsValueType ? 1 : 0);
                    break;
                /* s.Replace("a", "b"); : the new string is thrown away */
                case ExpressionStatementSyntax { Expression: InvocationExpressionSyntax { Expression: MemberAccessExpressionSyntax um } } us when m.GetSymbolInfo(((InvocationExpressionSyntax)us.Expression)).Symbol is IMethodSymbol u && !u.ReturnsVoid:
                    {
                        var home = u.ContainingType?.ToDisplayString();
                        if ((home == "string" && !u.IsStatic) || (home == "System.Linq.Enumerable" && u.IsExtensionMethod))
                            Row(b, "UNUSED", us.Expression.Span.Start, us.Expression.Span.End, um.Expression.Span.Start, um.Expression.Span.End, u.Name, home, Name(m.GetTypeInfo(um.Expression).Type), Name(u.ReturnType), Kind(m.GetTypeInfo(um.Expression).Type), um.Name.Span.Start, um.Name.Span.End);
                        goto default;
                    }
                case MethodDeclarationSyntax d:
                    Row(b, "DECL", d.Identifier.Span.Start, d.Identifier.Span.End, d.Identifier.ValueText, d.ParameterList.Parameters.Count, d.Modifiers.Any(SyntaxKind.StaticKeyword) ? 1 : 0, d.ReturnType.ToString(), d.Modifiers.Any(SyntaxKind.OverrideKeyword) ? 1 : 0, d.ReturnType.Span.Start);
                    break;
                case ForStatementSyntax f when f.Condition is BinaryExpressionSyntax { RawKind: (int)SyntaxKind.LessThanOrEqualExpression } k && k.Left is IdentifierNameSyntax w:
                    Row(b, "LOOP", k.Span.Start, k.Span.End, w.Identifier.ValueText, k.Right.ToString(), f.Statement.Span.Start, f.Statement.Span.End, string.Join(";", f.Incrementors.Select(z => z.ToString())), f.Declaration?.Variables.Count == 1 ? f.Declaration.Variables[0].Initializer?.Value.ToString() : "?");
                    break;
                default:
                    Print(b, v, node);
                    break;
            }
        return b.ToString();
    }
    /* a list printed gives its type's name, not its items */
    static void Print(StringBuilder b, View v, SyntaxNode node)
    {
        var m = v.Model; var shown = new List<ExpressionSyntax>();
        if (node is ExpressionStatementSyntax { Expression: InvocationExpressionSyntax { ArgumentList.Arguments.Count: 1 } p } && m.GetSymbolInfo(p).Symbol is IMethodSymbol { Name: "WriteLine" or "Write" } s && s.ContainingType.ToDisplayString() == "System.Console" && s.Parameters[0].Type.SpecialType == SpecialType.System_Object)
            shown.Add(p.ArgumentList.Arguments[0].Expression);
        if (node is InterpolationSyntax h) shown.Add(h.Expression);
        foreach (var x in shown)
        {
            var t = m.GetTypeInfo(x).Type; var k = Kind(t);
            if (k is "list" or "array" or "collection" or "sequence" or "map" && t.TypeKind != TypeKind.TypeParameter && !t.GetMembers("ToString").Any())
                Row(b, "PRINT", x.Span.Start, x.Span.End, Name(t), k);
        }
    }
    static string Element(ITypeSymbol t)
    {
        if (t is IArrayTypeSymbol a) return Name(a.ElementType);
        var i = t is INamedTypeSymbol n && n.OriginalDefinition.SpecialType == SpecialType.System_Collections_Generic_IEnumerable_T ? n : t?.AllInterfaces.FirstOrDefault(x => x.OriginalDefinition.SpecialType == SpecialType.System_Collections_Generic_IEnumerable_T);
        return i is null ? "" : Name(i.TypeArguments[0]);
    }
}
static class More
{
    public static bool IsSequence(this CSharpCompilation c, ITypeSymbol t) => t is INamedTypeSymbol { TypeKind: TypeKind.Interface } n && n.OriginalDefinition.SpecialType == SpecialType.System_Collections_Generic_IEnumerable_T;
}
