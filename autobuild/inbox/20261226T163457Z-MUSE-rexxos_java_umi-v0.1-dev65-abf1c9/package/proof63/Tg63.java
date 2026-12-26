// dev63 proof: ThreadGroup, daemon-exit, priority clamp, group
// uncaught handler. Architecture: Tom Dyer.
// Written by Muse (Muse Spark 1.3).
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.atomic.AtomicInteger;
public class Tg63 {
  static final CountDownLatch started = new CountDownLatch(2);
  static final CountDownLatch release = new CountDownLatch(1);
  static final AtomicInteger groupCaught = new AtomicInteger();
  static final AtomicInteger defaultCaught = new AtomicInteger();
  static final AtomicInteger threadCaught = new AtomicInteger();
  static class Park implements Runnable {
    public void run() {
      started.countDown();
      try { release.await(); } catch (InterruptedException e) { }
    }
  }
  static class CatchGroup extends ThreadGroup {
    CatchGroup(String n) { super(n); }
    public void uncaughtException(Thread t, Throwable e) {
      groupCaught.incrementAndGet();
    }
  }
  public static String check(String input) throws Exception {
    StringBuilder out = new StringBuilder();
    ThreadGroup main = Thread.currentThread().getThreadGroup();
    out.append(main.getName()).append(',')
       .append(main.getParent().getName()).append(',')
       .append(main.getParent().getParent() == null).append(';');
    ThreadGroup g = new ThreadGroup("g63");
    out.append(g.getParent() == main).append(',')
       .append(g.getMaxPriority()).append(',');
    g.setMaxPriority(6);
    out.append(g.getMaxPriority()).append(';');
    ThreadGroup child = new ThreadGroup(g, "child63");
    out.append(child.getParent() == g).append(',')
       .append(g.activeGroupCount()).append(',');
    ThreadGroup[] gs = new ThreadGroup[4];
    int ng = g.enumerate(gs);
    out.append(ng).append(',').append(gs[0] == child).append(';');
    Thread a = new Thread(g, new Park(), "a63");
    a.setPriority(10);
    out.append(a.getPriority()).append(','); // clamped to group max 6
    try { a.setPriority(0); out.append("no-throw,"); }
    catch (IllegalArgumentException e) { out.append("iae,"); }
    try { a.setPriority(11); out.append("no-throw;"); }
    catch (IllegalArgumentException e) { out.append("iae;"); }
    out.append(a.getThreadGroup() == g).append(',')
       .append(a.isDaemon()).append(';');
    Thread b = new Thread(child, new Park(), "b63");
    a.start(); b.start();
    started.await();
    out.append(g.activeCount()).append(',')
       .append(child.activeCount()).append(',');
    Thread[] ts = new Thread[4];
    int nt = g.enumerate(ts);
    boolean hasA = false, hasB = false;
    for (int i = 0; i < nt; i++) {
      if (ts[i] == a) hasA = true;
      if (ts[i] == b) hasB = true;
    }
    out.append(nt).append(',').append(hasA).append(',').append(hasB)
       .append(';');
    // daemon inheritance: child of a daemon thread is daemon
    final boolean[] inherit = new boolean[1];
    Thread maker = new Thread(new Runnable() {
      public void run() {
        Thread inner = new Thread(new Park());
        inherit[0] = inner.isDaemon();
      }
    });
    maker.setDaemon(true);
    maker.start(); maker.join();
    out.append(inherit[0]).append(';');
    // group interrupt wakes both parked threads
    g.interrupt();
    a.join(); b.join();
    out.append(a.isAlive()).append(',').append(b.isAlive()).append(',')
       .append(g.activeCount()).append(';');
    // uncaught: group override beats default; thread handler beats group
    Thread.setDefaultUncaughtExceptionHandler(
      new Thread.UncaughtExceptionHandler() {
        public void uncaughtException(Thread t, Throwable e) {
          defaultCaught.incrementAndGet();
        }
      });
    CatchGroup cg = new CatchGroup("cg63");
    Thread boom1 = new Thread(cg, new Runnable() {
      public void run() { throw new RuntimeException("x"); }
    });
    boom1.start(); boom1.join();
    Thread boom2 = new Thread(cg, new Runnable() {
      public void run() { throw new RuntimeException("y"); }
    });
    boom2.setUncaughtExceptionHandler(
      new Thread.UncaughtExceptionHandler() {
        public void uncaughtException(Thread t, Throwable e) {
          threadCaught.incrementAndGet();
        }
      });
    boom2.start(); boom2.join();
    Thread boom3 = new Thread(new Runnable() {
      public void run() { throw new RuntimeException("z"); }
    });
    boom3.start(); boom3.join();
    out.append(groupCaught.get()).append(',')
       .append(threadCaught.get()).append(',')
       .append(defaultCaught.get()).append(';');
    Thread.setDefaultUncaughtExceptionHandler(null);
    // destroy: empty group destroys; thread in destroyed group refused
    ThreadGroup dg = new ThreadGroup("dg63");
    dg.destroy();
    out.append(dg.isDestroyed()).append(',');
    try { new Thread(dg, new Park()); out.append("no-throw,"); }
    catch (IllegalThreadStateException e) { out.append("itse,"); }
    ThreadGroup busy = new ThreadGroup("busy63");
    Thread hold = new Thread(busy, new Park(), "hold63");
    // Park latch already released by interrupt path? release never counted
    // down; use a fresh short thread instead
    hold = new Thread(busy, new Runnable() {
      public void run() {
        try { Thread.sleep(400); } catch (InterruptedException e) { }
      }
    }, "hold63");
    hold.start();
    try { busy.destroy(); out.append("no-throw;"); }
    catch (IllegalThreadStateException e) { out.append("itse;"); }
    hold.join();
    out.append(busy.activeCount());
    return out.toString();
  }
  // daemon-exit: main method returns at once; the non-daemon thread
  // must finish (prints ND-DONE) before the job publishes, the daemon
  // sleeper must not block it (DAEMON-DONE never prints).
  public static String exit(String input) {
    Thread nd = new Thread(new Runnable() {
      public void run() {
        try { Thread.sleep(300); } catch (InterruptedException e) { }
        System.out.println("ND-DONE");
      }
    }, "nd63");
    Thread dm = new Thread(new Runnable() {
      public void run() {
        try { Thread.sleep(5000); } catch (InterruptedException e) { }
        System.out.println("DAEMON-DONE");
      }
    }, "dm63");
    dm.setDaemon(true);
    nd.start(); dm.start();
    return "exit-ok";
  }
  public static void main(String[] a) throws Exception {
    System.out.println(check("x"));
  }
}
