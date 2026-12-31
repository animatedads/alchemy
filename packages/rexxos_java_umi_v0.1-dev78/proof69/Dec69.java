// dev69 proof: MathContext honoured (constructors, constants,
// round/add/subtract/multiply/divide/plus/negate/abs/pow and
// BigDecimal constructors), scientific and engineering toString,
// exponent parsing, full stripTrailingZeros, precision().
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.MathContext;
import java.math.RoundingMode;
public class Dec69 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  public static String check(String input) {
    sb = new StringBuilder();
    p(MathContext.DECIMAL32); p(MathContext.DECIMAL64);
    p(MathContext.DECIMAL128); p(MathContext.UNLIMITED);
    p(MathContext.DECIMAL32 == MathContext.DECIMAL32);
    p(new MathContext("precision=5 roundingMode=CEILING"));
    p(new MathContext(0)); p(new MathContext(3).getPrecision());
    p(new MathContext(3).getRoundingMode());
    p(new MathContext(2, RoundingMode.HALF_EVEN).getRoundingMode());
    p(MathContext.DECIMAL32.equals(new MathContext(7, RoundingMode.HALF_EVEN)));
    p(new MathContext(2).hashCode() == new MathContext(2).hashCode());
    p(MathContext.DECIMAL32.getClass().getName());
    try { p(new MathContext(-1)); } catch (IllegalArgumentException e) { p("iae"); }
    try { p(new MathContext("precision=x roundingMode=UP")); }
    catch (IllegalArgumentException e) { p("iae"); }
    MathContext mc2 = new MathContext(2);
    MathContext mc2e = new MathContext(2, RoundingMode.HALF_EVEN);
    p(new BigDecimal("1.00").add(new BigDecimal("1.0"), mc2));
    p(new BigDecimal("123").subtract(new BigDecimal("1"), mc2));
    p(new BigDecimal("1.20").multiply(new BigDecimal("3.0"), new MathContext(10)));
    p(new BigDecimal("1.20").multiply(new BigDecimal("3.0"), mc2));
    p(new BigDecimal("12345").round(mc2));
    p(new BigDecimal("125").round(mc2)); p(new BigDecimal("125").round(mc2e));
    p(new BigDecimal("999").round(mc2)); p(new BigDecimal("-12345").round(mc2));
    p(new BigDecimal("0.00123").round(mc2)); p(new BigDecimal("0.000").round(mc2));
    p(new BigDecimal("12345").round(MathContext.UNLIMITED));
    p(new BigDecimal("5").divide(new BigDecimal("3"), mc2));
    p(new BigDecimal("500").divide(new BigDecimal("3"), mc2));
    p(new BigDecimal("1").divide(new BigDecimal("8"), new MathContext(10)));
    p(new BigDecimal("1.00").divide(new BigDecimal("2"), new MathContext(10)));
    p(new BigDecimal("0.00").divide(new BigDecimal("3"), mc2));
    p(new BigDecimal("0").divide(new BigDecimal("3"), mc2));
    p(new BigDecimal("1").divide(new BigDecimal("6"), new MathContext(4)));
    p(new BigDecimal("10").divide(new BigDecimal("3"), mc2));
    p(new BigDecimal("9999").divide(new BigDecimal("10"), mc2));
    p(new BigDecimal("25").divide(new BigDecimal("10"), mc2));
    p(new BigDecimal("25").divide(new BigDecimal("10"), mc2e));
    p(new BigDecimal("1").divide(new BigDecimal("7"), new MathContext(20)));
    p(new BigDecimal("123456789123456789").divide(new BigDecimal("3"), new MathContext(10)));
    try { p(new BigDecimal("1").divide(new BigDecimal("3"), MathContext.UNLIMITED)); }
    catch (ArithmeticException e) { p("ae"); }
    p(new BigDecimal("1").divide(new BigDecimal("8"), MathContext.UNLIMITED));
    try { p(new BigDecimal("1").divide(new BigDecimal("3"),
        new MathContext(2, RoundingMode.UNNECESSARY))); }
    catch (ArithmeticException e) { p("ae"); }
    try { p(new BigDecimal("125").round(new MathContext(2, RoundingMode.UNNECESSARY))); }
    catch (ArithmeticException e) { p("ae"); }
    p(new BigDecimal("123456789", mc2)); p(new BigDecimal(12345, mc2));
    p(new BigDecimal(12345L, mc2));
    p(new BigDecimal(BigInteger.valueOf(12345), mc2));
    p(new BigDecimal(BigInteger.valueOf(12345), 2, mc2));
    p(new BigDecimal("5").negate(mc2)); p(new BigDecimal("-12345").abs(mc2));
    p(new BigDecimal("12345").plus(mc2)); p(new BigDecimal("1.5").plus());
    p(new BigDecimal("2").pow(10, mc2));
    p(new BigDecimal("1.1").pow(3, new MathContext(5)));
    p(new BigDecimal("1.00").pow(2));
    p(new BigDecimal("2").pow(-2, new MathContext(5)));
    p(new BigDecimal("3").pow(-1, new MathContext(5)));
    try { p(new BigDecimal("2").pow(-1)); } catch (ArithmeticException e) { p("ae"); }
    // scientific / engineering / plain forms
    String[] forms = {"0","0.0","0.00","0E+1","0E+2","0E+3","0E+4","0E-7",
      "1E+1","12E+1","123E+1","1234E+1","1E+6","1.23E+4","1.23E+5",
      "1.23E-4","1.23E-7","100E+2","0.000001","0.0000001","123456789",
      "+1.5E2","1.5e-3","-1.23E+4"};
    for (String f : forms) {
      BigDecimal b = new BigDecimal(f);
      p(b); p(b.toEngineeringString()); p(b.toPlainString());
      p(b.scale()); p(b.precision());
    }
    p(new BigDecimal("0.00").stripTrailingZeros());
    p(new BigDecimal("600.0").stripTrailingZeros());
    p(new BigDecimal("600").stripTrailingZeros());
    p(new BigDecimal("1.2300").stripTrailingZeros());
    try { p(new BigDecimal("1.2.3")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigDecimal("abc")); } catch (NumberFormatException e) { p("nfe"); }
    return sb.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
