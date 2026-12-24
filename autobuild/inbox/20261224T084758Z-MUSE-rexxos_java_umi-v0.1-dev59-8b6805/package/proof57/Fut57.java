// dev57 proof cases, host-golden twin of make_fut57.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
public class Fut57 {
  static class Handler implements Thread.UncaughtExceptionHandler {
    final CountDownLatch latch; String msg;
    Handler(CountDownLatch l) { latch = l; }
    public void uncaughtException(Thread t, Throwable e) {
      msg = e.getMessage(); latch.countDown();
    }
  }
  static class ThrowRun implements Runnable {
    final String m; ThrowRun(String m) { this.m = m; }
    public void run() { throw new IllegalArgumentException(m); }
  }
  static class BlockCall implements Callable<Object> {
    final CountDownLatch latch; final CountDownLatch started;
    final AtomicInteger ai;
    BlockCall(CountDownLatch l, CountDownLatch st, AtomicInteger a) {
      latch = l; started = st; ai = a;
    }
    public Object call() throws Exception {
      started.countDown(); latch.await(); ai.incrementAndGet(); return Integer.valueOf(7);
    }
  }
  static class CountRun implements Runnable {
    final AtomicInteger ai; CountRun(AtomicInteger a) { ai = a; }
    public void run() { ai.incrementAndGet(); }
  }
  public static String check(String input) throws Exception {
    StringBuilder out = new StringBuilder();
    Handler h = new Handler(new CountDownLatch(1));
    Thread.setDefaultUncaughtExceptionHandler(h);
    ExecutorService pool = Executors.newSingleThreadExecutor();
    pool.execute(new ThrowRun("exec57"));
    h.latch.await();
    out.append(h.msg).append(';');
    pool.shutdown();
    out.append(pool.awaitTermination(5, TimeUnit.SECONDS)).append(';');

    AtomicInteger ai = new AtomicInteger(0);
    ExecutorService one = Executors.newSingleThreadExecutor();
    CountDownLatch latch = new CountDownLatch(1);
    CountDownLatch started = new CountDownLatch(1);
    Future<Object> bf = one.submit(new BlockCall(latch, started, ai));
    started.await();
    Future<?> q1 = one.submit(new CountRun(ai));
    Future<?> q2 = one.submit(new CountRun(ai));
    List<Runnable> unstarted = one.shutdownNow();
    out.append(unstarted.size()).append(',');
    out.append(q1.isCancelled()).append(',');
    try { q1.get(); out.append("nocancel"); }
    catch (CancellationException e) { out.append(true); }
    out.append(',');
    latch.countDown();
    out.append(((Integer) bf.get()).intValue()).append(',');
    out.append(ai.get()).append(',');
    out.append(one.awaitTermination(5, TimeUnit.SECONDS)).append(';');

    Handler h2 = new Handler(new CountDownLatch(1));
    Thread.setDefaultUncaughtExceptionHandler(h2);
    new Thread(new ThrowRun("thread57")).start();
    h2.latch.await();
    out.append(h2.msg).append(';');
    Thread.setDefaultUncaughtExceptionHandler(null);
    out.append(Thread.getDefaultUncaughtExceptionHandler() == null).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) throws Exception {
    System.out.println(check("input"));
  }
}
