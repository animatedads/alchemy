// dev75 proof: BigDecimal ulp/scaleByPowerOfTen/
// divideToIntegralValue/remainder (plain and MathContext),
// toBigInteger/toBigIntegerExact, byte/short/int/longValueExact,
// and the pow(int, MathContext) limit faults fixed in dev75.
// Golden is host JDK 21 output; BigDecimal results print with
// their scale so the scale rules are pinned, not just values.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
public class Dec75 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static void q(BigDecimal d) {
    sb.append(d).append(':').append(d.scale()).append(';'); }
  static BigDecimal d(String s) { return new BigDecimal(s); }
  static void dtiMc(MathContext mc) {
    String[][] pairs = {{"12345","10"},{"100","3"},{"12300","1"},
      {"12900","1"},{"1.00","0.3"},{"1000","0.1"},{"0.00","3"},
      {"1.2345","0.1"}};
    for (String[] pr : pairs) {
      try { q(d(pr[0]).divideToIntegralValue(d(pr[1]), mc)); }
        catch (ArithmeticException e) { p("ae"); }
      try { q(d(pr[0]).remainder(d(pr[1]), mc)); }
        catch (ArithmeticException e) { p("ae"); }
    }
  }
  public static String check(String input) {
    sb = new StringBuilder();
    // ulp, zero and negative scales included
    String[] ulps = {"0","0.00","0E+2","0E-2","1.23","-1.23",
      "1E+2","123E-5","1.00"};
    for (String s : ulps) q(d(s).ulp());
    // scaleByPowerOfTen, including int-range scale edges
    q(d("1.23").scaleByPowerOfTen(0));
    q(d("1.23").scaleByPowerOfTen(2));
    q(d("1.23").scaleByPowerOfTen(-2));
    q(d("1.23").scaleByPowerOfTen(5));
    q(d("0.00").scaleByPowerOfTen(3));
    q(d("0.00").scaleByPowerOfTen(-3));
    q(d("0E+2").scaleByPowerOfTen(1));
    q(d("-1.5").scaleByPowerOfTen(10));
    q(d("1").scaleByPowerOfTen(Integer.MAX_VALUE));
    q(d("0.00").scaleByPowerOfTen(Integer.MAX_VALUE));
    q(d("1").scaleByPowerOfTen(-Integer.MAX_VALUE));
    try { q(d("1.00").scaleByPowerOfTen(Integer.MIN_VALUE)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1E-2").scaleByPowerOfTen(-Integer.MAX_VALUE)); }
      catch (ArithmeticException e) { p("ae"); }
    // divideToIntegralValue + remainder, plain
    String[][] pairs = {{"10","3"},{"-10","3"},{"10","-3"},
      {"1.00","2"},{"1.00","0.3"},{"10","0.3"},{"0.00","3"},
      {"0","3.00"},{"5","10"},{"1E+2","3"},{"100","0.07"},
      {"1.5","0.4"},{"-1.5","0.4"},{"123.45","0.01"},{"1","3"},
      {"10.0","2.00"},{"0.5","0.5"},{"1000","1.00"},
      {"1000","10.00"},{"100","3.00"},{"5.00","0.5"},
      {"50.0","0.5"},{"0.0","100"},{"100","10.0"},
      {"999999999999999999999","7"},
      {"123456789012345678901234567890","987654321"}};
    for (String[] pr : pairs) {
      BigDecimal a = d(pr[0]), b = d(pr[1]);
      BigDecimal quot = a.divideToIntegralValue(b);
      q(quot); q(a.remainder(b));
      p(quot.multiply(b).add(a.remainder(b)).compareTo(a) == 0);
    }
    try { q(d("1").divideToIntegralValue(d("0"))); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1").remainder(d("0.00"))); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1").divideToIntegralValue(null)); }
      catch (NullPointerException e) { p("npe"); }
    try { q(d("1").remainder(null)); }
      catch (NullPointerException e) { p("npe"); }
    // MathContext forms: precision caps the integral quotient
    // after trailing-zero stripping, never rounds it, and does
    // not round the remainder
    dtiMc(MathContext.UNLIMITED);
    dtiMc(new MathContext(1));
    dtiMc(new MathContext(2));
    dtiMc(new MathContext(3));
    dtiMc(new MathContext(5, RoundingMode.HALF_UP));
    dtiMc(new MathContext(3, RoundingMode.UNNECESSARY));
    dtiMc(new MathContext(0, RoundingMode.UNNECESSARY));
    try { q(d("100").divideToIntegralValue(d("3"), null)); }
      catch (NullPointerException e) { p("npe"); }
    try { q(d("100").remainder(d("3"), null)); }
      catch (NullPointerException e) { p("npe"); }
    try { q(d("100").remainder(null, MathContext.DECIMAL32)); }
      catch (NullPointerException e) { p("npe"); }
    // pow(int, MathContext): dev69 form, dev75 limit faults
    q(d("1.5").pow(2, new MathContext(3)));
    q(d("1.5").pow(-2, new MathContext(3)));
    q(d("1.5").pow(-2, new MathContext(5, RoundingMode.HALF_EVEN)));
    q(d("2").pow(10, new MathContext(3)));
    q(d("2").pow(-10, new MathContext(5, RoundingMode.HALF_EVEN)));
    q(d("0").pow(0, MathContext.UNLIMITED));
    q(d("0.00").pow(2, MathContext.DECIMAL32));
    q(d("-2").pow(3, MathContext.UNLIMITED));
    q(d("1.00").pow(2, new MathContext(3)));
    q(d("1.00").pow(2, new MathContext(2, RoundingMode.UNNECESSARY)));
    q(d("10").pow(-3, new MathContext(3)));
    q(d("999").pow(2, new MathContext(5, RoundingMode.HALF_EVEN)));
    q(d("1.1").pow(100, new MathContext(5)));
    q(d("1.1").pow(-100, new MathContext(5)));
    q(d("0.10").pow(-2, new MathContext(10)));
    q(d("1").pow(9999999, MathContext.DECIMAL32));
    q(d("-1").pow(9999999, MathContext.DECIMAL32));
    q(d("1").pow(999999999));
    try { q(d("1.5").pow(-2, MathContext.UNLIMITED)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("10").pow(-3, MathContext.UNLIMITED)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("0").pow(-1, new MathContext(3))); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("2").pow(2, null)); }
      catch (NullPointerException e) { p("npe"); }
    try { q(d("1").pow(10000000, MathContext.DECIMAL32)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1").pow(-10000000, MathContext.DECIMAL32)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1").pow(1000000000)); }
      catch (ArithmeticException e) { p("ae"); }
    try { q(d("1.5").pow(2, new MathContext(2, RoundingMode.UNNECESSARY))); }
      catch (ArithmeticException e) { p("ae"); }
    // toBigInteger / toBigIntegerExact
    String[] tbis = {"123.99","-123.99","0.99","-0.99","1E+10",
      "0.00","-0.5","12345678901234567890.5","100.000","1E-10",
      "-9223372036854775808.9"};
    for (String s : tbis) {
      p(d(s).toBigInteger());
      try { p(d(s).toBigIntegerExact()); }
        catch (ArithmeticException e) { p("ae"); }
    }
    p(d("1E+100").toBigInteger());
    // byte/short/int/longValueExact at and past boundaries,
    // fraction refusal included
    String[] exacts = {"127.0","127.1","-128.0","128","32767.00",
      "-32768","2147483647","2147483648","-2147483648",
      "9223372036854775807","9223372036854775808",
      "-9223372036854775808","1E+2","0.0","1.5","-1.5"};
    for (String s : exacts) {
      try { p(d(s).byteValueExact()); }
        catch (ArithmeticException e) { p("ae"); }
      try { p(d(s).shortValueExact()); }
        catch (ArithmeticException e) { p("ae"); }
      try { p(d(s).intValueExact()); }
        catch (ArithmeticException e) { p("ae"); }
      try { p(d(s).longValueExact()); }
        catch (ArithmeticException e) { p("ae"); }
    }
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
