// dev80 proof: uncaught exceptions answer as errors, not OK/"0"
// (Claude REQ-00018189), and a service answer over the guest
// byte[] bound raises OutOfMemoryError instead of ending the
// guest. Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import org.netrexx.umi.UmiService;
public class Throw80 {
  public static int boom() { throw new RuntimeException("bang80"); }
  public static int div0() { int z = 0; return 1 / z; }
  public static int ok0() {
    System.out.println("UNCAUGHT java/lang/RuntimeException");
    return 0;
  }
  public static void main(String[] args) {
    throw new IllegalStateException("main80");
  }
  public static int big() {
    byte[] r = UmiService.call("big", new byte[0]);
    return r.length;
  }
  public static String bigcaught() {
    try {
      byte[] r = UmiService.call("big", new byte[0]);
      return "no-oom:" + r.length;
    } catch (OutOfMemoryError e) {
      byte[] r = UmiService.call("echo", new byte[] {1, 2, 3});
      return "oom-then-echo:" + r.length + ":" + (r[0] + r[1] + r[2]);
    }
  }
}
