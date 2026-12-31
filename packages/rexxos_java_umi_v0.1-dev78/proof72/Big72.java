// dev72 proof: BigInteger bitwise and modular completion --
// and/or/xor/not, bitLength/bitCount, test/set/clear/flipBit,
// getLowestSetBit, mod, modInverse, modPow (negative exponent
// via the inverse, as the JDK).
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigInteger;
public class Big72 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static BigInteger b(String s) { return new BigInteger(s); }
  public static String check(String input) {
    sb = new StringBuilder();
    // and/or/xor/not: two's complement, negatives included
    String[][] pairs = {
      {"12","10"},{"-12","10"},{"12","-10"},{"-12","-10"},
      {"0","-1"},{"-1","-1"},{"255","15"},{"-256","255"},
      {"12345678901234567890","98765432109876543210"},
      {"-12345678901234567890","98765432109876543210"},
      {"170141183460469231731687303715884105727","340282366920938463463374607431768211455"},
      {"-170141183460469231731687303715884105728","170141183460469231731687303715884105727"}};
    for (String[] pr : pairs) {
      BigInteger x = b(pr[0]), y = b(pr[1]);
      p(x.and(y)); p(x.or(y)); p(x.xor(y));
    }
    String[] ns = {"0","1","-1","5","-6","-12345678901234567890",
      "170141183460469231731687303715884105727"};
    for (String s : ns) p(b(s).not());
    // bitLength / bitCount / getLowestSetBit
    String[] vs = {"0","1","2","3","7","8","255","256","-1","-2",
      "-3","-4","-5","-8","-255","-256","-257",
      "1267650600228229401496703205376",   // 2^100
      "-1267650600228229401496703205376",  // -2^100
      "-1267650600228229401496703205377",  // -(2^100+1)
      "1606938044258990275541962092341162602522202993782792835301376", // 2^200
      "123456789012345678901234567890"};
    for (String s : vs) {
      BigInteger x = b(s);
      p(x.bitLength()); p(x.bitCount()); p(x.getLowestSetBit());
    }
    // testBit / setBit / clearBit / flipBit
    BigInteger t = b("12345678901234567890");
    p(t.testBit(0)); p(t.testBit(1)); p(t.testBit(63));
    p(t.testBit(200));
    BigInteger nt = b("-12345678901234567890");
    p(nt.testBit(0)); p(nt.testBit(1)); p(nt.testBit(63));
    p(nt.testBit(200));
    p(b("-1").testBit(500)); p(b("0").testBit(500));
    p(b("0").setBit(200)); p(b("-1").setBit(200));
    p(b("8").setBit(3)); p(b("8").clearBit(3));
    p(b("7").clearBit(1)); p(b("-8").clearBit(3));
    p(b("-8").setBit(0)); p(b("-8").flipBit(0));
    p(b("-8").flipBit(3)); p(b("0").flipBit(127));
    p(b("170141183460469231731687303715884105727").clearBit(126));
    try { p(t.testBit(-1)); } catch (ArithmeticException e) { p("ae"); }
    try { p(t.setBit(-1)); } catch (ArithmeticException e) { p("ae"); }
    try { p(t.clearBit(-2)); } catch (ArithmeticException e) { p("ae"); }
    try { p(t.flipBit(-3)); } catch (ArithmeticException e) { p("ae"); }
    // mod: JDK semantics, result in [0, m)
    p(b("17").mod(b("5"))); p(b("-17").mod(b("5")));
    p(b("17").mod(b("1"))); p(b("-17").mod(b("1")));
    p(b("12345678901234567890").mod(b("97")));
    p(b("-12345678901234567890").mod(b("97")));
    try { p(b("17").mod(b("0"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("17").mod(b("-5"))); } catch (ArithmeticException e) { p("ae"); }
    // modInverse
    p(b("3").modInverse(b("7"))); p(b("-3").modInverse(b("7")));
    p(b("1").modInverse(b("97"))); p(b("96").modInverse(b("97")));
    p(b("5").modInverse(b("1"))); p(b("0").modInverse(b("1")));
    BigInteger prime255 = b("57896044618658097711785492504343953926634992332820282019728792003956564819949"); // 2^255-19
    BigInteger inv = b("12345678901234567890").modInverse(prime255);
    p(inv); p(b("12345678901234567890").multiply(inv).mod(prime255));
    BigInteger inv2 = b("-987654321").modInverse(prime255);
    p(inv2); p(b("-987654321").multiply(inv2).mod(prime255));
    try { p(b("6").modInverse(b("9"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("0").modInverse(b("7"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("2").modInverse(b("4"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("3").modInverse(b("0"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("3").modInverse(b("-7"))); } catch (ArithmeticException e) { p("ae"); }
    // modPow: positive, zero and negative exponents
    p(b("2").modPow(b("10"), b("1000")));
    p(b("-2").modPow(b("3"), b("5")));
    p(b("-2").modPow(b("4"), b("5")));
    p(b("5").modPow(b("0"), b("7")));
    p(b("0").modPow(b("0"), b("7")));
    p(b("0").modPow(b("5"), b("7")));
    p(b("5").modPow(b("3"), b("1")));
    p(b("3").modPow(b("-1"), b("7")));
    p(b("3").modPow(b("-2"), b("7")));
    p(b("-3").modPow(b("-3"), b("11")));
    p(b("5").modPow(b("-1"), b("1")));
    BigInteger prime127 = b("170141183460469231731687303715884105727"); // 2^127-1
    p(b("123456789").modPow(b("987654321"), prime127));
    p(b("123456789").modPow(b("-987654321"), prime127));
    p(b("2").modPow(prime127.subtract(BigInteger.ONE), prime127));
    try { p(b("2").modPow(b("3"), b("0"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("2").modPow(b("3"), b("-5"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("2").modPow(b("-1"), b("4"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("0").modPow(b("-1"), b("7"))); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("6").modPow(b("-2"), b("9"))); } catch (ArithmeticException e) { p("ae"); }
    // pow negative exponent refuses, as the JDK (dev72)
    try { p(b("2").pow(-1)); } catch (ArithmeticException e) { p("ae"); }
    p(b("2").pow(64)); p(b("-3").pow(5)); p(b("5").pow(0));
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
