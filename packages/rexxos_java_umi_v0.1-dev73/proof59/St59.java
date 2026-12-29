// dev59 proof: stack traces. Host-golden twin of make_st59.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
public class St59 {
  static class MyEx extends RuntimeException { MyEx(String m) { super(m); } }
  static void deep() { throw new MyEx("boom"); }
  static void mid() { deep(); }
  static int div() { int z = 0; return 1 / z; }
  static Exception make() { return new Exception("made"); }
  static Exception refill(Exception e) { e.fillInStackTrace(); return e; }
  static String el(StackTraceElement e) {
    return e.getClassName() + "." + e.getMethodName() + "(" +
      e.getFileName() + ":" + e.getLineNumber() + "," + e.isNativeMethod() + ")";
  }
  public static String check(String input) {
    StringBuilder out = new StringBuilder();
    try { mid(); } catch (MyEx e) {
      StackTraceElement[] t = e.getStackTrace();
      out.append(el(t[0])).append(';').append(el(t[1])).append(';')
         .append(t[2].getMethodName()).append(';').append(e.toString()).append(';');
      e.printStackTrace();
    }
    try { div(); } catch (ArithmeticException e) {
      out.append(el(e.getStackTrace()[0])).append(';');
    }
    Exception made = make();
    out.append(made.getStackTrace()[0].getMethodName()).append(',');
    refill(made);
    out.append(made.getStackTrace()[0].getMethodName()).append(';');
    Exception cause = new Exception("cause");
    Exception wrap = new Exception("wrap", cause);
    out.append(wrap.getCause().getMessage()).append(',')
       .append(wrap.getCause().getStackTrace()[0].getMethodName()).append(';');
    made.addSuppressed(new Exception("s1"));
    made.addSuppressed(new Exception("s2"));
    out.append(made.getSuppressed().length).append(',')
       .append(made.getSuppressed()[1].getMessage()).append(',');
    try { made.addSuppressed(made); out.append("noself"); }
    catch (IllegalArgumentException e) { out.append("self:").append(e.getMessage()); }
    out.append(';');
    made.setStackTrace(new StackTraceElement[] {
      new StackTraceElement("C", "m", "F.java", 7),
      new StackTraceElement("C", "n", null, -2),
      new StackTraceElement("C", "o", null, -1),
      new StackTraceElement("C", "p", "F.java", -1) });
    for (StackTraceElement e : made.getStackTrace()) out.append(e).append('|');
    out.append(';');
    try { made.setStackTrace(null); out.append("nonpe"); }
    catch (NullPointerException e) { out.append("npe"); }
    out.append(';');
    StackTraceElement[] tt = Thread.currentThread().getStackTrace();
    out.append(tt[0].getClassName()).append('.').append(tt[0].getMethodName())
       .append(',').append(tt[1].getMethodName()).append(';');
    out.append(made.getLocalizedMessage());
    return out.toString();
  }
  public static void main(String[] a) { System.out.println(check("x")); }
}
