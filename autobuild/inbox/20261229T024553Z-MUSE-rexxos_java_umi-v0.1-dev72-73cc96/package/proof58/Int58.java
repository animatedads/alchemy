// dev58 proof: thread interruption. Host-golden twin of make_int58.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
public class Int58 {
  static class Sleeper implements Runnable {
    final CountDownLatch started = new CountDownLatch(1);
    volatile String outcome = "none";
    public void run() {
      started.countDown();
      try { Thread.sleep(60000); outcome = "slept"; }
      catch (InterruptedException e) {
        outcome = "ie:" + Thread.currentThread().isInterrupted();
      }
    }
  }
  static class Waiter implements Runnable {
    final Object lock = new Object();
    final CountDownLatch started = new CountDownLatch(1);
    volatile String outcome = "none";
    public void run() {
      synchronized (lock) {
        started.countDown();
        try { lock.wait(); outcome = "waited"; }
        catch (InterruptedException e) { outcome = "ie"; }
      }
    }
  }
  static class BlockCall implements Callable<Object> {
    final CountDownLatch started; final CountDownLatch done;
    final CountDownLatch release = new CountDownLatch(1);
    BlockCall(CountDownLatch s, CountDownLatch d) { started = s; done = d; }
    public Object call() {
      started.countDown();
      try { release.await(); return "ran"; }
      catch (InterruptedException e) { done.countDown(); return "ie"; }
    }
  }
  public static String check(String input) throws Exception {
    StringBuilder out = new StringBuilder();
    // flag semantics on current thread
    Thread.currentThread().interrupt();
    out.append(Thread.currentThread().isInterrupted()).append(',');
    out.append(Thread.interrupted()).append(',');
    out.append(Thread.interrupted()).append(';');
    Thread.currentThread().interrupt();
    try { Thread.sleep(0); out.append("nosleep"); }
    catch (InterruptedException e) { out.append("ie"); }
    out.append(',').append(Thread.currentThread().isInterrupted()).append(';');
    // sleep interrupted in another thread
    Sleeper sl = new Sleeper(); Thread t1 = new Thread(sl); t1.start();
    sl.started.await(); t1.interrupt(); t1.join();
    out.append(sl.outcome).append(',').append(t1.isAlive()).append(';');
    // Object.wait interrupted
    Waiter w = new Waiter(); Thread t2 = new Thread(w); t2.start();
    w.started.await(); t2.interrupt(); t2.join();
    out.append(w.outcome).append(',').append(t2.isAlive()).append(';');
    // Future cancel(false) on running: cancels, does not interrupt
    ExecutorService pool = Executors.newSingleThreadExecutor();
    CountDownLatch started = new CountDownLatch(1);
    CountDownLatch done = new CountDownLatch(1);
    BlockCall bc = new BlockCall(started, done);
    Future<Object> f = pool.submit(bc);
    started.await();
    out.append(f.cancel(false)).append(',');
    out.append(f.isCancelled()).append(',');
    out.append(f.cancel(true)).append(',');
    try { f.get(); out.append("noget"); }
    catch (CancellationException e) { out.append("ce"); }
    bc.release.countDown();
    Future<Object> g = pool.submit(new Callable<Object>() {
      public Object call() throws Exception {
        Thread.sleep(0);
        return Integer.valueOf(Thread.currentThread().isInterrupted() ? 9 : 7);
      }
    });
    out.append(',').append(((Integer) g.get()).intValue()).append(';');
    pool.shutdown();
    out.append(pool.awaitTermination(5, TimeUnit.SECONDS)).append(';');
    // Future cancel(true) interrupts the runner
    ExecutorService pool3 = Executors.newSingleThreadExecutor();
    CountDownLatch started3 = new CountDownLatch(1);
    CountDownLatch done3 = new CountDownLatch(1);
    Future<Object> h = pool3.submit(new BlockCall(started3, done3));
    started3.await();
    out.append(h.cancel(true)).append(',');
    out.append(h.isCancelled()).append(',');
    try { h.get(); out.append("noget"); }
    catch (CancellationException e) { out.append("ce"); }
    done3.await();
    pool3.shutdown();
    out.append(',').append(pool3.awaitTermination(5, TimeUnit.SECONDS)).append(';');
    // shutdownNow interrupts the running task
    ExecutorService pool2 = Executors.newSingleThreadExecutor();
    CountDownLatch started2 = new CountDownLatch(1);
    CountDownLatch done2 = new CountDownLatch(1);
    pool2.submit(new BlockCall(started2, done2));
    started2.await();
    out.append(pool2.shutdownNow().size()).append(',');
    done2.await();
    out.append(pool2.awaitTermination(5, TimeUnit.SECONDS)).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) throws Exception {
    System.out.println(check("input"));
  }
}
