// dev56 proof cases, host-golden twin of make_fut56.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
public class Fut56 {
  static class ThrowCall implements Callable<Object> {
    public Object call() { throw new IllegalStateException("boom56"); }
  }
  static class OkCall implements Callable<Object> {
    public Object call() { return Integer.valueOf(42); }
  }
  static class BlockCall implements Callable<Object> {
    final CountDownLatch latch; final AtomicInteger ai;
    BlockCall(CountDownLatch l, AtomicInteger a) { latch = l; ai = a; }
    public Object call() throws Exception {
      latch.await(); ai.incrementAndGet(); return Integer.valueOf(7);
    }
  }
  static class ThrowRun implements Runnable {
    public void run() { throw new IllegalArgumentException("run56"); }
  }
  static class CountRun implements Runnable {
    final AtomicInteger ai;
    CountRun(AtomicInteger a) { ai = a; }
    public void run() { ai.incrementAndGet(); }
  }
  public static String check(String input) throws Exception {
    StringBuilder out = new StringBuilder();
    ExecutorService pool = Executors.newFixedThreadPool(2);
    Future<?> f = pool.submit(new ThrowCall());
    try { f.get(); out.append("noexc"); }
    catch (ExecutionException e) {
      out.append(e.getCause() instanceof IllegalStateException).append(',');
      out.append(e.getCause().getMessage());
    }
    out.append(';');
    f = pool.submit(new ThrowRun());
    try { f.get(); out.append("noexc"); }
    catch (ExecutionException e) {
      out.append(e.getCause() instanceof IllegalArgumentException);
    }
    out.append(';');
    f = pool.submit(new ThrowRun(), (Object) "preset");
    try { f.get(); out.append("noexc"); }
    catch (ExecutionException e) {
      out.append(e.getCause() instanceof IllegalArgumentException);
    }
    out.append(';');
    f = pool.submit(new OkCall());
    out.append(((Integer) f.get(5, TimeUnit.SECONDS)).intValue()).append(',');
    out.append(f.cancel(false)).append(',');
    out.append(f.isDone()).append(',');
    out.append(f.isCancelled()).append(';');
    pool.shutdown();
    out.append(pool.awaitTermination(5, TimeUnit.SECONDS)).append(';');

    AtomicInteger ai = new AtomicInteger(0);
    ExecutorService one = Executors.newSingleThreadExecutor();
    CountDownLatch latch = new CountDownLatch(1);
    Future<Object> bf = one.submit(new BlockCall(latch, ai));
    try { bf.get(60, TimeUnit.MILLISECONDS); out.append("notimeout"); }
    catch (TimeoutException e) { out.append(true); }
    out.append(',');
    latch.countDown();
    out.append(((Integer) bf.get()).intValue()).append(',');
    out.append(ai.get()).append(';');

    CountDownLatch latch2 = new CountDownLatch(1);
    Future<Object> bf2 = one.submit(new BlockCall(latch2, ai));
    Future<?> qf = one.submit(new CountRun(ai));
    out.append(qf.cancel(false)).append(',');
    out.append(qf.isCancelled()).append(',');
    out.append(qf.isDone()).append(',');
    try { qf.get(); out.append("nocancel"); }
    catch (CancellationException e) { out.append(true); }
    out.append(',');
    latch2.countDown();
    out.append(((Integer) bf2.get()).intValue()).append(',');
    out.append(ai.get()).append(';');
    one.shutdown();
    out.append(one.awaitTermination(5, TimeUnit.SECONDS)).append(',');
    out.append(one.isTerminated()).append(';');

    ExecutorService three = Executors.newSingleThreadExecutor();
    out.append(three.awaitTermination(40, TimeUnit.MILLISECONDS)).append(',');
    three.shutdown();
    out.append(three.awaitTermination(5, TimeUnit.SECONDS)).append(';');

    out.append(TimeUnit.MILLISECONDS.toNanos(2)).append(',');
    out.append(TimeUnit.SECONDS.toMillis(3)).append(',');
    out.append(TimeUnit.MILLISECONDS.convert(2, TimeUnit.SECONDS)).append(',');
    out.append(TimeUnit.MILLISECONDS.name()).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) throws Exception {
    System.out.println(check("input"));
  }
}
