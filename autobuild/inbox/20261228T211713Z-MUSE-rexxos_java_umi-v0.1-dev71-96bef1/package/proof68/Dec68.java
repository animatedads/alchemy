// dev68 proof: BigDecimal rounding modes honoured (divide/setScale),
// exact divide, divide-by-zero refusal, RoundingMode native enum.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.RoundingMode;
public class Dec68 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  public static String check(String input) {
    sb = new StringBuilder();
    RoundingMode[] modes = RoundingMode.values();
    p(modes.length); p(modes.getClass().getName());
    for (RoundingMode m : modes) { p(m.name()); p(m.ordinal()); }
    p(RoundingMode.valueOf("HALF_EVEN") == RoundingMode.HALF_EVEN);
    p(RoundingMode.HALF_UP.equals(RoundingMode.HALF_UP));
    try { RoundingMode.valueOf("SIDEWAYS"); p("no-throw"); }
    catch (IllegalArgumentException e) { p("iae"); }
    BigDecimal five = new BigDecimal("5"), three = new BigDecimal("3");
    BigDecimal nfive = new BigDecimal("-5");
    for (RoundingMode m : modes) {
      try { p(five.divide(three, 2, m)); } catch (ArithmeticException e) { p("ae"); }
    }
    for (RoundingMode m : modes) {
      try { p(nfive.divide(three, 2, m)); } catch (ArithmeticException e) { p("ae"); }
    }
    p(new BigDecimal("2.5").setScale(0, RoundingMode.HALF_EVEN));
    p(new BigDecimal("3.5").setScale(0, RoundingMode.HALF_EVEN));
    p(new BigDecimal("2.5").setScale(0, RoundingMode.HALF_UP));
    p(new BigDecimal("2.5").setScale(0, RoundingMode.HALF_DOWN));
    p(new BigDecimal("-2.5").setScale(0, RoundingMode.HALF_EVEN));
    p(new BigDecimal("-2.5").setScale(0, RoundingMode.CEILING));
    p(new BigDecimal("-2.5").setScale(0, RoundingMode.FLOOR));
    p(new BigDecimal("-2.5").setScale(0, RoundingMode.UP));
    p(new BigDecimal("1.005").setScale(2, RoundingMode.HALF_UP));
    p(new BigDecimal("1.005").setScale(2, RoundingMode.HALF_EVEN));
    p(new BigDecimal("1.015").setScale(2, RoundingMode.HALF_EVEN));
    p(new BigDecimal("5.00").divide(three, RoundingMode.HALF_UP));
    p(five.divide(three, RoundingMode.DOWN));
    p(five.divide(three, 2, BigDecimal.ROUND_HALF_UP));
    p(new BigDecimal("2.1").setScale(0, BigDecimal.ROUND_CEILING));
    p(BigDecimal.ROUND_UP); p(BigDecimal.ROUND_UNNECESSARY);
    p(new BigDecimal("1").divide(new BigDecimal("8")));
    p(new BigDecimal("1.00").divide(new BigDecimal("2")));
    p(new BigDecimal("1").divide(new BigDecimal("40")));
    try { p(new BigDecimal("1").divide(three)); } catch (ArithmeticException e) { p("ae"); }
    try { p(five.divide(BigDecimal.ZERO)); } catch (ArithmeticException e) { p("ae"); }
    try { p(five.divide(BigDecimal.ZERO, 2, RoundingMode.HALF_UP)); } catch (ArithmeticException e) { p("ae"); }
    try { p(new BigInteger("5").divide(BigInteger.ZERO)); } catch (ArithmeticException e) { p("ae"); }
    try { p(new BigInteger("5").remainder(BigInteger.ZERO)); } catch (ArithmeticException e) { p("ae"); }
    p(new BigDecimal("4").divide(new BigDecimal("2"), 0, RoundingMode.UNNECESSARY));
    p(new BigDecimal("2.500").setScale(1, RoundingMode.UNNECESSARY));
    p(BigDecimal.ZERO); p(BigDecimal.ONE); p(BigDecimal.TEN); p(BigDecimal.ZERO.scale());
    p(BigDecimal.ZERO == BigDecimal.ZERO);
    p(new BigDecimal("123456789123456789.5").setScale(0, RoundingMode.HALF_EVEN));
    p(new BigDecimal("12350").setScale(-2, RoundingMode.HALF_UP).toPlainString());
    p(new BigDecimal("12345").setScale(-2, RoundingMode.HALF_UP).toPlainString());
    p(new BigDecimal("0.004").setScale(2, RoundingMode.UP));
    p(new BigDecimal("-0.004").setScale(2, RoundingMode.UP));
    p(new BigDecimal("-0.004").setScale(2, RoundingMode.CEILING));
    p(new BigDecimal("7").divide(new BigDecimal("-3"), 1, RoundingMode.FLOOR));
    p(new BigDecimal("7").divide(new BigDecimal("-3"), 1, RoundingMode.CEILING));
    return sb.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
