// UmiMessageTest.java -- a Java job that asks its MI while it runs (dev69).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 28 Dec 2026.
// org.netrexx.umi.UmiService and UmiServiceException: Muse (Muse Spark 1.3), Java µMI dev61.
import org.netrexx.umi.UmiService;
import org.netrexx.umi.UmiServiceException;
public class UmiMessageTest {
  static byte[] pattern(int n) { byte[] a = new byte[n]; for (int i = 0; i < n; i++) a[i] = (byte) (i * 7 + 3); return a; }
  public static String sum(int n) throws Exception {           // n small requests; the MI answers k*k
    int s = 0;
    for (int k = 1; k <= n; k++) s += Integer.parseInt(UmiService.call("SQUARE", "" + k));
    return "sum " + s;
  }
  public static String big(int n) throws Exception {           // n bytes there and back, more than one message
    byte[] in = pattern(n), out = UmiService.call("ECHO", in);
    if (out.length != n) return "length " + out.length;
    for (int i = 0; i < n; i++) if (out[i] != in[i]) return "byte " + i;
    return "same " + n;
  }
  public static String grow(int n) throws Exception {          // dev71: a small request, n bytes back
    byte[] out = UmiService.call("GROW", ("" + n).getBytes());
    if (out.length != n) return "length " + out.length;
    for (int i = 0; i < n; i++) if (out[i] != (byte) ('a' + i % 26)) return "byte " + i;
    return "whole " + n;
  }
  public static String fails(int n) throws Exception {         // the MI's error is an exception here, and the next request works
    String r;
    try { UmiService.call("BAD", ""); r = "no error"; } catch (UmiServiceException e) { r = "error " + (e.getMessage().indexOf("not today") >= 0); }
    return r + ", then " + UmiService.call("SQUARE", "" + n);
  }
  public static String alone(int n) throws Exception {         // no handler on the MI: refused at once, no wait
    try { return "answer " + UmiService.call("SQUARE", "" + n); } catch (IllegalStateException e) { return "refused"; }
  }
  public static String forbidden(int n) throws Exception { return "answer " + UmiService.call("FORMAT_DISK", "" + n); }
}
