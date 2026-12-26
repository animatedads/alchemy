// dev60 proof: other-thread stack traces, getAllStackTraces, thread
// identity (name/daemon/priority). Architecture: Tom Dyer.
// Written by Muse (Muse Spark 1.3).
import java.util.Map;
import java.util.concurrent.CountDownLatch;
public class Tr60 {
  static final CountDownLatch started = new CountDownLatch(1);
  static final CountDownLatch release = new CountDownLatch(1);
  static class Worker implements Runnable {
    public void run() { deep(); }
    void deep() {
      started.countDown();
      try { release.await(); } catch (InterruptedException e) { }
    }
  }
  public static String check(String input) throws Exception {
    StringBuilder out = new StringBuilder();
    Thread unstarted = new Thread();
    out.append(unstarted.getStackTrace().length).append(',');
    Thread worker = new Thread(new Worker(), "worker-60");
    worker.setDaemon(true);
    worker.setPriority(7);
    out.append(worker.getName()).append(',').append(worker.isDaemon())
       .append(',').append(worker.getPriority()).append(';');
    worker.start();
    started.await();
    StackTraceElement[] wt = worker.getStackTrace();
    out.append(wt[0].getClassName()).append('.').append(wt[0].getMethodName())
       .append(',').append(wt[1].getMethodName()).append(';');
    Map<Thread, StackTraceElement[]> all = Thread.getAllStackTraces();
    out.append(all.size()).append(',').append(all.containsKey(worker))
       .append(',').append(all.get(worker)[0].getMethodName())
       .append(',').append(all.get(Thread.currentThread())[0].getMethodName())
       .append(',').append(all.get(Thread.currentThread())[1].getMethodName())
       .append(';');
    out.append(Thread.currentThread().getName()).append(',')
       .append(Thread.currentThread() == Thread.currentThread()).append(';');
    release.countDown();
    worker.join();
    out.append(worker.isAlive()).append(',')
       .append(worker.getStackTrace().length).append(';');
    worker.setName("renamed");
    out.append(worker.getName());
    return out.toString();
  }
  public static void main(String[] a) throws Exception {
    System.out.println(check("x"));
  }
}
