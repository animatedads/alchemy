// dev71 proof: exact divide without the 64-digit cap, sqrt
// precision to 2000, BigInteger/BigDecimal JDK hashCode.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.MathContext;
import java.util.HashMap;
public class Dec71 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static void div(String a, String b) {
    BigDecimal q = new BigDecimal(a).divide(new BigDecimal(b));
    p(q); p(q.scale());
  }
  public static String check(String input) {
    sb = new StringBuilder();
    // exact divide: preferred scale, signs, zero
    div("1.00","2"); div("10","4"); div("600","3"); div("1","40");
    div("3","6"); div("7","28"); div("1.5","0.3"); div("100","8");
    div("1","-2"); div("-1","-8"); div("0.00","2"); div("0","8");
    div("0","0.5"); div("0.00","0.5"); div("1","2.5");
    try { div("1","3"); } catch (ArithmeticException e) { p("ae"); }
    try { div("1","6"); } catch (ArithmeticException e) { p("ae"); }
    try { div("1","0"); } catch (ArithmeticException e) { p("ae"); }
    // exact quotients far past the old 64-extra-digit cap
    BigDecimal q1 = BigDecimal.ONE.divide(
      new BigDecimal(BigInteger.ONE.shiftLeft(200)));
    p(q1); p(q1.scale()); p(q1.precision());
    BigDecimal q2 = BigDecimal.ONE.divide(
      new BigDecimal(BigInteger.valueOf(5).pow(150)));
    p(q2); p(q2.scale());
    BigDecimal q3 = new BigDecimal("3").divide(
      new BigDecimal(BigInteger.ONE.shiftLeft(100)
        .multiply(BigInteger.valueOf(5).pow(90))));
    p(q3); p(q3.scale());
    // sqrt precision past the old 900 cap: precision + ends
    BigDecimal r = new BigDecimal("2").sqrt(new MathContext(1500));
    p(r.precision()); p(r.toString().length());
    p(r.toString().substring(0, 20));
    p(r.toString().substring(r.toString().length() - 20));
    BigDecimal r2 = new BigDecimal("2").sqrt(new MathContext(2000));
    p(r2.precision());
    p(r2.toString().substring(r2.toString().length() - 20));
    try { p(new BigDecimal("2").sqrt(new MathContext(2001))); }
    catch (ArithmeticException e) { p("ae"); }
    // BigInteger shifts (dev71; shiftLeft was unresolved)
    p(BigInteger.ONE.shiftLeft(200));
    p(new BigInteger("-3").shiftRight(1));
    p(new BigInteger("-1").shiftRight(99));
    p(new BigInteger("100").shiftRight(2));
    p(new BigInteger("5").shiftLeft(-1));
    p(new BigInteger("5").shiftRight(-3));
    p(BigInteger.ZERO.shiftLeft(50));
    // BigInteger / BigDecimal hashCode: JDK values
    String[] bi = {"0","1","-1","2","123456789",
      "12345678901234567890","-987654321987654321","4294967296",
      "18446744073709551616","-18446744073709551617"};
    for (String s : bi) p(new BigInteger(s).hashCode());
    String[] bd = {"0","0.00","1","1.0","1.00","-1.5","123.45",
      "1E+2","0.001","12345678901234567890.5","-0.00"};
    for (String s : bd) p(new BigDecimal(s).hashCode());
    // equal keys must find each other in a HashMap
    HashMap<BigDecimal,String> m = new HashMap<BigDecimal,String>();
    m.put(new BigDecimal("123.45"), "hit");
    p(m.get(new BigDecimal("123.45")));
    HashMap<BigInteger,String> m2 = new HashMap<BigInteger,String>();
    m2.put(new BigInteger("12345678901234567890"), "hit2");
    p(m2.get(new BigInteger("12345678901234567890")));
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
