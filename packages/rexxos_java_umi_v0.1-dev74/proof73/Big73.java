// dev73 proof: BigInteger byte/radix completion -- andNot,
// toByteArray, byte[] and signum/magnitude constructors,
// divideAndRemainder, toString(radix), BigInteger(String, radix),
// and strict plain String validation.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.math.BigInteger;
public class Big73 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static BigInteger b(String s) { return new BigInteger(s); }
  static void pb(byte[] a) {
    sb.append(a.length).append(':');
    for (int i = 0; i < a.length; i++) {
      if (i > 0) sb.append(',');
      sb.append(a[i]);
    }
    sb.append(';');
  }
  public static String check(String input) {
    sb = new StringBuilder();
    // andNot: two's complement, negatives included
    String[][] pairs = {
      {"12","10"},{"-12","10"},{"12","-10"},{"-12","-10"},
      {"0","-1"},{"-1","0"},{"-1","-1"},{"255","15"},{"-256","255"},
      {"12345678901234567890","98765432109876543210"},
      {"-12345678901234567890","98765432109876543210"},
      {"170141183460469231731687303715884105727","340282366920938463463374607431768211455"},
      {"-170141183460469231731687303715884105728","170141183460469231731687303715884105727"}};
    for (String[] pr : pairs) p(b(pr[0]).andNot(b(pr[1])));
    // toByteArray: minimal two's complement, zero is [0]
    String[] vs = {"0","1","-1","127","128","255","256","-128","-129",
      "-255","-256","32767","32768","-32768","-32769",
      "12345678901234567890","-12345678901234567890",
      "170141183460469231731687303715884105727",
      "-170141183460469231731687303715884105728",
      "57896044618658097711785492504343953926634992332820282019728792003956564819949"};
    for (String s : vs) {
      byte[] a = b(s).toByteArray();
      pb(a);
      p(new BigInteger(a));            // round-trip
      p(new BigInteger(a).equals(b(s)));
    }
    p(b("255").toByteArray().getClass().getName());
    // BigInteger(byte[]): two's complement forms
    pb(new BigInteger(new byte[]{0}).toByteArray());
    p(new BigInteger(new byte[]{127}));
    p(new BigInteger(new byte[]{0,-128}));
    p(new BigInteger(new byte[]{-128}));
    p(new BigInteger(new byte[]{-1}));
    p(new BigInteger(new byte[]{0,0,1}));
    p(new BigInteger(new byte[]{-1,-1}));
    p(new BigInteger(new byte[]{1,0}));
    p(new BigInteger(new byte[]{-1,0}));
    try { p(new BigInteger(new byte[0])); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger((byte[]) null)); }
      catch (NullPointerException e) { p("npe"); }
    // BigInteger(int, byte[]): signum/magnitude
    p(new BigInteger(1, new byte[]{0,0,-128}));
    p(new BigInteger(-1, new byte[]{-128}));
    p(new BigInteger(0, new byte[]{0,0}));
    p(new BigInteger(1, new byte[0]));
    p(new BigInteger(-1, new byte[0]));
    p(new BigInteger(0, new byte[0]));
    p(new BigInteger(-1, new byte[]{1,0,0}));
    try { p(new BigInteger(2, new byte[]{1})); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger(-2, new byte[]{1})); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger(0, new byte[]{0,1})); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger(1, (byte[]) null)); }
      catch (NullPointerException e) { p("npe"); }
    // divideAndRemainder: quotient truncates, remainder takes
    // the dividend's sign, typed BigInteger[2]
    String[][] dps = {{"17","5"},{"-17","5"},{"17","-5"},{"-17","-5"},
      {"0","7"},{"5","17"},{"-5","17"},
      {"123456789012345678901234567890","987654321"},
      {"-123456789012345678901234567890","987654321"},
      {"170141183460469231731687303715884105727","123456789"}};
    for (String[] pr : dps) {
      BigInteger[] qr = b(pr[0]).divideAndRemainder(b(pr[1]));
      p(qr.length); p(qr[0]); p(qr[1]);
      p(qr[0].multiply(b(pr[1])).add(qr[1]).equals(b(pr[0])));
    }
    p(b("17").divideAndRemainder(b("5")).getClass().getName());
    try { p(b("17").divideAndRemainder(b("0"))[0]); }
      catch (ArithmeticException e) { p("ae"); }
    // toString(radix), invalid radix defaults to 10 as the JDK
    p(b("255").toString(16)); p(b("-255").toString(16));
    p(b("255").toString(2)); p(b("8").toString(8));
    p(b("35").toString(36)); p(b("1295").toString(36));
    p(b("0").toString(2)); p(b("-1").toString(2));
    p(b("12345678901234567890").toString(16));
    p(b("-12345678901234567890").toString(36));
    p(b("170141183460469231731687303715884105727").toString(16));
    p(b("255").toString(1)); p(b("255").toString(37));
    p(b("-255").toString(0)); p(b("255").toString(-5));
    p(b("255").toString(10));
    // BigInteger(String, radix)
    p(new BigInteger("ff", 16)); p(new BigInteger("FF", 16));
    p(new BigInteger("-ff", 16)); p(new BigInteger("+ff", 16));
    p(new BigInteger("z", 36)); p(new BigInteger("1010", 2));
    p(new BigInteger("-1010", 2)); p(new BigInteger("000123", 10));
    p(new BigInteger("7fffffffffffffffffffffffffffffff", 16));
    p(new BigInteger(b("-12345678901234567890").toString(36), 36));
    try { p(new BigInteger("10", 1)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("10", 37)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("12g", 16)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("2", 2)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("", 10)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("-", 10)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger("+", 16)); }
      catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger(" 12", 10)); }
      catch (NumberFormatException e) { p("nfe"); }
    // plain BigInteger(String): strict, leading + accepted
    p(b("+42")); p(b("-0")); p(b("000123")); p(b("-987654321"));
    try { p(b("12a")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("-")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("+")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b(" 12")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("12 ")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("1_000")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("--1")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(b("+-1")); } catch (NumberFormatException e) { p("nfe"); }
    try { p(new BigInteger((String) null)); }
      catch (NullPointerException e) { p("npe"); }
    return sb.toString();
  }
  public static void main(String[] args) {
    System.out.println(check("input"));
  }
}
