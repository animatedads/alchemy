// dev76 proof: BigDecimal divideAndRemainder (plain and
// MathContext) returning a typed BigDecimal[2], BigDecimal
// min/max (identity on equal values, as the JDK), BigInteger
// min/max re-proved, and compareTo/min/max at scale extremes.
// Golden is host JDK 21 output except one documented token:
// the 1E+5000 divideAndRemainder at the end, where the JDK
// answers a quotient at scale -5000 and this guest refuses
// ArithmeticException under the stated 4500-digit cap (the
// dev75 cap, inherited). BigDecimal results print with their
// scale so the scale rules are pinned, not just values.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.MathContext;
import java.math.RoundingMode;
public class Dec76 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static void q(BigDecimal d) {
    sb.append(d).append(':').append(d.scale()).append(';'); }
  static BigDecimal d(String s) { return new BigDecimal(s); }
  static void dr(BigDecimal a, BigDecimal b) {
    BigDecimal[] qr = a.divideAndRemainder(b);
    p(qr.length); q(qr[0]); q(qr[1]);
    p(qr[0].multiply(b).add(qr[1]).compareTo(a) == 0);
  }
  static void drMc(MathContext mc) {
    String[][] pairs = {{"12345","10"},{"100","3"},{"12300","1"},
      {"12900","1"},{"1.00","0.3"},{"1000","0.1"},{"0.00","3"},
      {"1.2345","0.1"},{"-12345","10"},{"12345","-10"}};
    for (String[] pr : pairs) {
      try {
        BigDecimal[] qr = d(pr[0]).divideAndRemainder(d(pr[1]), mc);
        q(qr[0]); q(qr[1]);
      } catch (ArithmeticException e) { p("ae"); }
    }
  }
  public static String check(String input) {
    sb = new StringBuilder();
    // divideAndRemainder plain: quotient truncates toward zero,
    // remainder takes the dividend sign, scales as the JDK
    String[][] pairs = {{"10","3"},{"-10","3"},{"10","-3"},
      {"-10","-3"},{"1.00","2"},{"1.00","0.3"},{"10","0.3"},
      {"0.00","3"},{"0","3.00"},{"5","10"},{"1E+2","3"},
      {"100","0.07"},{"1.5","0.4"},{"-1.5","0.4"},{"123.45","0.01"},
      {"1","3"},{"10.0","2.00"},{"0.5","0.5"},{"1000","1.00"},
      {"1000","10.00"},{"100","3.00"},{"5.00","0.5"},{"50.0","0.5"},
      {"0.0","100"},{"100","10.0"},{"1.00","1.0"},
      {"999999999999999999999","7"},
      {"123456789012345678901234567890","987654321"},
      {"-123456789012345678901234567890","987654321"}};
    for (String[] pr : pairs) dr(d(pr[0]), d(pr[1]));
    // typed array: component type and store check
    BigDecimal[] qr = d("10").divideAndRemainder(d("3"));
    p(qr.getClass().getComponentType().getName());
    try { ((Object[]) qr)[0] = "x"; p("stored"); }
      catch (ArrayStoreException e) { p("ase"); }
    try { dr(d("1"), d("0")); } catch (ArithmeticException e) { p("ae"); }
    try { dr(d("1"), d("0.00")); } catch (ArithmeticException e) { p("ae"); }
    try { d("1").divideAndRemainder(null); }
      catch (NullPointerException e) { p("npe"); }
    // MathContext forms: precision caps the integral quotient
    // after trailing-zero stripping, never rounds it or the
    // remainder; refusal exactly when divideToIntegralValue does
    drMc(MathContext.UNLIMITED);
    drMc(new MathContext(1));
    drMc(new MathContext(2));
    drMc(new MathContext(3));
    drMc(new MathContext(5, RoundingMode.HALF_UP));
    drMc(new MathContext(3, RoundingMode.UNNECESSARY));
    drMc(new MathContext(0, RoundingMode.UNNECESSARY));
    drMc(MathContext.DECIMAL32);
    try { d("100").divideAndRemainder(d("3"), null); }
      catch (NullPointerException e) { p("npe"); }
    try { d("100").divideAndRemainder(null, MathContext.DECIMAL32); }
      catch (NullPointerException e) { p("npe"); }
    // null MathContext is refused before the zero divisor,
    // as the JDK (checked on host JDK 21)
    try { d("100").divideAndRemainder(d("0"), null); }
      catch (NullPointerException e) { p("npe"); }
      catch (ArithmeticException e) { p("ae"); }
    try { d("100").divideAndRemainder(d("0"), MathContext.DECIMAL32); }
      catch (ArithmeticException e) { p("ae"); }
    // scale extremes: preferred quotient scale clamps to the
    // int range, remainder scale follows (JDK 21 checked)
    dr(d("1E-2147483647"), d("1E+2147483647"));
    dr(d("0E-2147483647"), d("1E+2147483647"));
    dr(d("0"), d("1E-2147483647"));
    dr(d("0"), d("1E+2147483647"));
    dr(d("1.00"), d("1E+2147483647"));
    dr(new BigDecimal(BigInteger.ZERO, Integer.MIN_VALUE),
       new BigDecimal(BigInteger.ONE, Integer.MAX_VALUE));
    dr(new BigDecimal(BigInteger.ZERO, Integer.MAX_VALUE),
       new BigDecimal(BigInteger.ONE, Integer.MIN_VALUE));
    // min/max: value order, identity (this on equal values,
    // the argument otherwise), zero scales, negatives
    String[][] mm = {{"1.00","1.0"},{"1.0","1.00"},{"0.5","1.0"},
      {"2.00","1.0"},{"-1.5","-1.4"},{"-1.4","-1.5"},{"0.00","0E+2"},
      {"0E+2","0.00"},{"0","-0.00"},{"-5","5"},{"1E+100","2"},
      {"2","1E+100"},{"0.001","0.0009"},{"123.45","123.450"}};
    for (String[] pr : mm) {
      BigDecimal a = d(pr[0]), b = d(pr[1]);
      BigDecimal lo = a.min(b), hi = a.max(b);
      q(lo); p(lo == a); p(lo == b);
      q(hi); p(hi == a); p(hi == b);
      p(a.compareTo(b));
    }
    // min/max/compareTo at scale extremes (no alignment blowup)
    BigDecimal big = d("1").scaleByPowerOfTen(Integer.MAX_VALUE);
    BigDecimal small = d("1").scaleByPowerOfTen(-Integer.MAX_VALUE);
    q(big.min(small)); q(big.max(small));
    q(big.negate().min(small.negate()));
    q(big.negate().max(small.negate()));
    p(big.compareTo(small)); p(small.compareTo(big));
    p(big.min(big) == big);
    BigDecimal zeroMin =
      new BigDecimal(BigInteger.ZERO, Integer.MIN_VALUE);
    BigDecimal zeroMax =
      new BigDecimal(BigInteger.ZERO, Integer.MAX_VALUE);
    q(zeroMin.min(zeroMax)); p(zeroMin.min(zeroMax) == zeroMin);
    q(zeroMin.max(zeroMax)); p(zeroMin.max(zeroMax) == zeroMin);
    p(zeroMin.compareTo(zeroMax));
    try { d("1").min(null); } catch (NullPointerException e) { p("npe"); }
    try { d("1").max(null); } catch (NullPointerException e) { p("npe"); }
    try { d("1").compareTo(null); }
      catch (NullPointerException e) { p("npe"); }
    // BigInteger min/max (dev74) re-proved with identity
    BigInteger x = new BigInteger("12345678901234567890");
    BigInteger y = new BigInteger("-5");
    p(x.min(y)); p(x.min(y) == y); p(x.max(y)); p(x.max(y) == x);
    p(x.min(x) == x); p(y.max(y) == y);
    // stated cap deviation (see header): guest refuses where
    // the JDK answers scale -5000; golden token hand-set to ae
    try { p(d("1E+5000").divideAndRemainder(BigDecimal.ONE)[0].scale()); }
      catch (ArithmeticException e) { p("ae"); }
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
