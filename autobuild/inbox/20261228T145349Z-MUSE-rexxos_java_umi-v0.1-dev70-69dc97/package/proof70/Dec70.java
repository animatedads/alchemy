// dev70 proof: exact double constructor, canonical valueOf(double),
// char[] constructors, sqrt(MathContext).
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
public class Dec70 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  public static String check(String input) {
    sb = new StringBuilder();
    // exact double constructor
    p(new BigDecimal(0.1)); p(new BigDecimal(0.1).scale());
    p(new BigDecimal(1.5)); p(new BigDecimal(-2.5));
    p(new BigDecimal(0.0)); p(new BigDecimal(-0.0));
    p(new BigDecimal(1.0E7)); p(new BigDecimal(123456789.123456789));
    p(new BigDecimal(Double.MIN_VALUE).scale());
    p(new BigDecimal(Double.MIN_VALUE).precision());
    p(new BigDecimal(Double.MAX_VALUE).precision());
    p(new BigDecimal(0.1, new MathContext(5)));
    p(new BigDecimal(0.1, MathContext.DECIMAL32));
    try { p(new BigDecimal(Double.NaN)); }
    catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigDecimal(Double.POSITIVE_INFINITY)); }
    catch (NumberFormatException e) { p("nfe"); }
    // canonical valueOf(double)
    double[] ds = {0.1, 1.0E7, 1.0E-4, 1234567.0, 1.5, -2.5, 1.0E21,
      1.0E-7, 0.0, -0.0, 3.141592653589793, 0.001, 0.0001, 100.0,
      9999999.0, 10000000.0, 2.2250738585072014E-308, 4.9E-324,
      1.7976931348623157E308, 0.30000000000000004, 123.456};
    for (double d : ds) { p(BigDecimal.valueOf(d));
      p(BigDecimal.valueOf(d).scale()); }
    try { p(BigDecimal.valueOf(Double.NaN)); }
    catch (NumberFormatException e) { p("nfe"); }
    try { p(BigDecimal.valueOf(Double.NEGATIVE_INFINITY)); }
    catch (NumberFormatException e) { p("nfe"); }
    // char[] constructors
    p(new BigDecimal("123.45".toCharArray()));
    char[] c = "xx-1.23E+2yy".toCharArray();
    p(new BigDecimal(c, 2, 8));
    p(new BigDecimal(c, 2, 8, new MathContext(2)));
    p(new BigDecimal("98765".toCharArray(), new MathContext(2)));
    try { p(new BigDecimal(c, 2, 99)); }
    catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigDecimal(c, -1, 3)); }
    catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigDecimal(new char[0])); }
    catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigDecimal("1.2.3".toCharArray())); }
    catch (NumberFormatException e) { p("nfe"); }
    // sqrt
    String[] ss = {"2","2.00","4","4.00","4.0000","100","100.00",
      "1E+2","1.00","0.01","0.0100","6.25","6.2500","0","0.00",
      "0E+2","0E-2","9E+10","1E-10","123456789","3","0.4","400.0",
      "15241578750190521"};
    MathContext[] mcs = {MathContext.UNLIMITED, new MathContext(5),
      new MathContext(11), new MathContext(1)};
    for (String s : ss) for (MathContext m : mcs) {
      try { BigDecimal r = new BigDecimal(s).sqrt(m);
        p(r); p(r.scale()); }
      catch (ArithmeticException e) { p("ae"); p("x"); } }
    p(new BigDecimal("2").sqrt(new MathContext(2, RoundingMode.CEILING)));
    p(new BigDecimal("2").sqrt(new MathContext(2, RoundingMode.FLOOR)));
    p(new BigDecimal("2").sqrt(new MathContext(2, RoundingMode.UP)));
    p(new BigDecimal("2").sqrt(new MathContext(2, RoundingMode.DOWN)));
    p(new BigDecimal("2").sqrt(new MathContext(2, RoundingMode.HALF_DOWN)));
    p(new BigDecimal("6.25").sqrt(new MathContext(2, RoundingMode.UNNECESSARY)));
    try { p(new BigDecimal("2").sqrt(
        new MathContext(2, RoundingMode.UNNECESSARY))); }
    catch (ArithmeticException e) { p("ae"); }
    try { p(new BigDecimal("-1").sqrt(new MathContext(5))); }
    catch (ArithmeticException e) { p("ae"); }
    // full mc precision: the JDK returns 9 digits for
    // sqrt(0.4, precision 10); this guest returns all 10,
    // correctly rounded (stated deviation, README dev70)
    p(new BigDecimal("0.4").sqrt(new MathContext(10)));
    p(new BigDecimal("2").sqrt(MathContext.DECIMAL64));
    p(new BigDecimal("2").sqrt(MathContext.DECIMAL128));
    return sb.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
