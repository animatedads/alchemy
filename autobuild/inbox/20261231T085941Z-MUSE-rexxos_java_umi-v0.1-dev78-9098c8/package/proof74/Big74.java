// dev74 proof: BigInteger sqrt/exact/min/max/primality/Random
// constructors, closing the dev73 named gap. Deterministic parts
// are host-JDK21 golden; Random parts assert shape (bit length,
// primality, reproducibility), since the guest Random stream is
// xorshift, not the JDK LCG sequence.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigInteger;
import java.security.SecureRandom;
import java.util.Random;
public class Big74 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static BigInteger b(String s) { return new BigInteger(s); }
  public static String check(String input) {
    sb = new StringBuilder();
    p(BigInteger.TWO);
    p(BigInteger.TWO == BigInteger.TWO);
    // min/max
    String[][] pairs = {{"5","3"},{"3","5"},{"-5","3"},{"5","5"},
      {"0","-1"},{"-170141183460469231731687303715884105728",
       "170141183460469231731687303715884105727"}};
    for (String[] pr : pairs) {
      p(b(pr[0]).min(b(pr[1]))); p(b(pr[0]).max(b(pr[1])));
    }
    // exact values at and past every boundary
    p(b("127").byteValueExact()); p(b("-128").byteValueExact());
    p(b("32767").shortValueExact()); p(b("-32768").shortValueExact());
    p(b("2147483647").intValueExact());
    p(b("-2147483648").intValueExact());
    p(b("9223372036854775807").longValueExact());
    p(b("-9223372036854775808").longValueExact());
    p(b("0").longValueExact());
    String[][] over = {{"128","b"},{"-129","b"},{"32768","s"},
      {"-32769","s"},{"2147483648","i"},{"-2147483649","i"},
      {"9223372036854775808","l"},{"-9223372036854775809","l"}};
    for (String[] ov : over) {
      try {
        if (ov[1].equals("b")) p(b(ov[0]).byteValueExact());
        else if (ov[1].equals("s")) p(b(ov[0]).shortValueExact());
        else if (ov[1].equals("i")) p(b(ov[0]).intValueExact());
        else p(b(ov[0]).longValueExact());
      } catch (ArithmeticException e) { p("ae"); }
    }
    // sqrt and sqrtAndRemainder
    String[] sq = {"0","1","2","3","4","15","16","17","99","100",
      "15241578750190521","15241578750190520",
      "170141183460469231731687303715884105727",
      "340282366920938463463374607431768211456",
      "340282366920938463463374607431768211455",
      "123456789012345678901234567890123456789"};
    for (String s : sq) {
      BigInteger[] sr = b(s).sqrtAndRemainder();
      p(b(s).sqrt()); p(sr[0]); p(sr[1]);
      p(sr[0].multiply(sr[0]).add(sr[1]).equals(b(s)));
    }
    p(b("16").sqrtAndRemainder().getClass().getName());
    try { p(b("-1").sqrt()); } catch (ArithmeticException e) { p("ae"); }
    try { p(b("-4").sqrtAndRemainder()[0]); }
      catch (ArithmeticException e) { p("ae"); }
    // isProbablePrime: primes, Carmichael numbers, strong
    // pseudoprimes, negatives, certainty conventions
    String[] cand = {"-7","-2","-1","0","1","2","3","4","5","9","97",
      "561","1105","1729","2047","3215031751","2147483647",
      "2305843009213693951","2305843009213693953",
      "170141183460469231731687303715884105727",
      "170141183460469231731687303715884105729",
      "618970019642690137449562111","618970019642690137449562113"};
    for (String s : cand) p(b(s).isProbablePrime(50));
    p(b("561").isProbablePrime(0));
    p(b("561").isProbablePrime(-5));
    p(b("4").isProbablePrime(1));
    // nextProbablePrime
    String[] nxt = {"0","1","2","3","4","14","90","97","1000000",
      "170141183460469231731687303715884105727"};
    for (String s : nxt) p(b(s).nextProbablePrime());
    try { p(b("-7").nextProbablePrime()); }
      catch (ArithmeticException e) { p("ae"); }
    // Random constructor: shape and reproducibility
    p(new BigInteger(0, new Random(42)));
    BigInteger r1 = new BigInteger(256, new Random(42));
    BigInteger r2 = new BigInteger(256, new Random(42));
    p(r1.equals(r2)); p(r1.signum() >= 0); p(r1.bitLength() <= 256);
    p(new BigInteger(1, new Random(7)).bitLength() <= 1);
    try { p(new BigInteger(-1, new Random(1))); }
      catch (IllegalArgumentException e) { p("iae"); }
    try { p(new BigInteger(8, (Random) null)); }
      catch (NullPointerException e) { p("npe"); }
    // probable prime generation: exact bit length, prime, odd
    BigInteger pp = BigInteger.probablePrime(64, new Random(1234));
    p(pp.bitLength()); p(pp.isProbablePrime(100)); p(pp.testBit(0));
    BigInteger pp2 = new BigInteger(128, 10, new Random(99));
    p(pp2.bitLength()); p(pp2.isProbablePrime(100)); p(pp2.testBit(0));
    try { p(BigInteger.probablePrime(1, new Random(1))); }
      catch (ArithmeticException e) { p("ae"); }
    try { p(new BigInteger(1, 10, new Random(1))); }
      catch (ArithmeticException e) { p("ae"); }
    p(BigInteger.probablePrime(2, new Random(1)).bitLength());
    // SecureRandom arguments draw fresh RDRAND, fail closed
    BigInteger sp = BigInteger.probablePrime(64, new SecureRandom());
    p(sp.bitLength()); p(sp.isProbablePrime(100));
    BigInteger sr2 = new BigInteger(128, new SecureRandom());
    p(sr2.signum() >= 0); p(sr2.bitLength() <= 128);
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
