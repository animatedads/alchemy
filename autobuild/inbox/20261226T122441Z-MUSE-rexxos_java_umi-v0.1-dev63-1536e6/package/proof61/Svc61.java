// dev61 proof: message-slot service exchange vs a fake-MI parent.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import org.netrexx.umi.UmiService;
import org.netrexx.umi.UmiServiceException;
public class Svc61 {
  static long sum(byte[] a) { long s = 0; for (byte b : a) s = s * 31 + (b & 0xff); return s; }
  static byte[] pat(int n, int seed) {
    byte[] a = new byte[n];
    for (int i = 0; i < n; i++) a[i] = (byte) (i * 7 + seed);
    return a;
  }
  public static String check(String mode) throws Exception {
    StringBuilder out = new StringBuilder();
    if (mode.equals("nohandler")) {
      try { UmiService.call("echo", new byte[3]); out.append("no-refusal"); }
      catch (IllegalStateException e) { out.append("refused:").append(e.getMessage()); }
      return out.toString();
    }
    if (mode.equals("echo")) {
      int[] sizes = {0, 4092, 4096, 50000, 1048563};
      for (int n : sizes) {
        byte[] in = pat(n, 3);
        byte[] r = UmiService.call("echo", in);
        out.append(n).append(':').append(r.length).append(':')
           .append(sum(r) == sum(in)).append(';');
      }
      out.append(UmiService.call("echo", "hello-slot"));
      return out.toString();
    }
    if (mode.equals("many")) {
      int ok = 0;
      for (int i = 0; i < 300; i++) {
        byte[] r = UmiService.call("echo", pat(i % 97, i));
        if (r.length == i % 97 && sum(r) == sum(pat(i % 97, i))) ok++;
      }
      return "many:" + ok;
    }
    if (mode.equals("error")) {
      try { UmiService.call("boom", pat(10, 1)); out.append("no-error;"); }
      catch (UmiServiceException e) {
        out.append("err:").append(e.getCode()).append(':').append(e.getMessage()).append(';');
      }
      byte[] r = UmiService.call("echo", pat(5, 9));
      out.append("after:").append(r.length).append(':').append(sum(r) == sum(pat(5, 9)));
      return out.toString();
    }
    if (mode.equals("toobig")) {
      try { UmiService.call("echo", new byte[1048576]); out.append("no-refusal;"); }
      catch (UmiServiceException e) { out.append("refused:").append(e.getCode()).append(';'); }
      byte[] r = UmiService.call("echo", pat(4, 2));
      out.append("after:").append(r.length);
      return out.toString();
    }
    if (mode.equals("hostile")) {
      byte[] stale = UmiService.call("badseq", pat(3, 1));
      out.append("badseq-stale-ignored:").append(stale.length).append(';');
      String[] ops = {"badgen", "badlen", "badstatus", "badreserved", "badframe"};
      for (String op : ops) {
        try { UmiService.call(op, pat(3, 1)); out.append(op).append(":no-error;"); }
        catch (UmiServiceException e) { out.append(op).append(':').append(e.getCode()).append(';'); }
      }
      byte[] r = UmiService.call("echo", pat(6, 4));
      out.append("after:").append(r.length).append(':').append(sum(r) == sum(pat(6, 4)));
      return out.toString();
    }
    if (mode.equals("concurrent")) {
      final String[] res = new String[4];
      Thread[] ts = new Thread[4];
      for (int t = 0; t < 4; t++) {
        final int id = t;
        ts[t] = new Thread(new Runnable() {
          public void run() {
            int ok = 0;
            for (int i = 0; i < 25; i++) {
              byte[] in = pat(3000 + id * 1000 + i, id * 31 + i);
              byte[] r = UmiService.call("echo", in);
              if (r.length == in.length && sum(r) == sum(in)) ok++;
            }
            res[id] = "" + ok;
          }
        });
      }
      for (Thread t : ts) t.start();
      for (Thread t : ts) t.join();
      return "conc:" + res[0] + "," + res[1] + "," + res[2] + "," + res[3];
    }
    if (mode.equals("interrupt")) {
      final String[] res = new String[1];
      Thread t = new Thread(new Runnable() {
        public void run() {
          byte[] r = UmiService.call("slow", pat(8, 5));
          res[0] = r.length + ":" + Thread.currentThread().isInterrupted();
        }
      });
      t.start();
      Thread.sleep(50);
      t.interrupt();
      t.join();
      return "int:" + res[0];
    }
    return "unknown-mode";
  }
}
