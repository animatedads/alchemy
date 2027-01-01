using System; using System.Collections.Generic; using System.Reflection;
namespace Ns { class A { public static int N = int.Parse("q"); } class G<T> { public class In { public static int N = int.Parse("q"); } } }
abstract class Abs { } class Priv { Priv() { } } class Fin { public static string Log = ""; } interface IFace { }
class Boom { static Boom() { try { Fin.Log += "in;"; throw new Exception("one"); } finally { Fin.Log += "fin;"; } } public static int X; public void M() { } }
class Deep { public static int Y = Boom.X + 1; } class Self { static Self() { try { throw new Exception("z"); } catch (Exception) { Fin.Log += "caught;"; } } public static int Q = 3; }
class DeepCtor { public DeepCtor() { var x = Boom.X; } } class Ho<T> where T : new() { public T V = new T(); } class Nest { public Nest() { new Ho<DeepCtor>(); } }
class P { class Inner { public static int N = int.Parse("q"); } static string All(Exception e) { string r = ""; for (Exception x = e; x != null; x = x.InnerException) r += x.GetType() + ": " + x.Message + " <- "; return r; }
 static void T(string w, Func<object> f) { try { object o = f(); Console.WriteLine(w + " " + (o ?? "null")); } catch (Exception e) { Console.WriteLine(w + " " + All(e)); } }
 static T Make<T>() where T : new() { return new T(); }
 static void Main() {
  T("ns", () => Ns.A.N); T("nested", () => Inner.N); T("gen nested", () => Ns.G<int>.In.N); T("boom", () => Boom.X); T("log", () => Fin.Log); T("deep", () => Deep.Y); T("deep2", () => Deep.Y); T("log", () => Fin.Log); T("self", () => Self.Q); T("log", () => Fin.Log);
  T("same", () => { Exception a = null, b = null; try { var x = Boom.X; } catch (Exception e) { a = e; } try { Boom.X = 5; } catch (Exception e) { b = e; } return a == b; }); T("name", () => { try { return Inner.N; } catch (TypeInitializationException e) { return e.TypeName; } });
  T("new deep", () => Make<DeepCtor>()); T("nest", () => Make<Nest>()); T("finally", () => { string s = ""; try { try { s += Boom.X; } finally { s += "f"; } } catch (TypeInitializationException) { s += "c"; } return s; });
  T("abs", () => Activator.CreateInstance<Abs>()); T("priv", () => Activator.CreateInstance<Priv>()); T("iface", () => Activator.CreateInstance<IFace>()); T("str", () => Activator.CreateInstance<string>()); T("obj", () => Make<object>()); T("arr", () => Activator.CreateInstance<int[]>()); T("t abs", () => Activator.CreateInstance(typeof(Abs))); T("t int", () => Activator.CreateInstance(typeof(int))); T("t list", () => ((List<string>)Activator.CreateInstance(typeof(List<string>))).Count); T("t str", () => Activator.CreateInstance(typeof(string))); T("t priv", () => Activator.CreateInstance(typeof(Priv))); T("t date", () => Activator.CreateInstance(typeof(DateTime)));
  T("ctor", () => new TargetInvocationException("m", new Exception("i"))); T("ctor2", () => All(new TargetInvocationException(new Exception("i")))); T("ctor3", () => All(new TypeInitializationException("Foo", new Exception("i")))); T("ctor4", () => All(new MissingMethodException()) + All(new MissingMemberException("x")) + All(new MissingMethodException("C", "M")) + All(new MissingFieldException()));
 } }
