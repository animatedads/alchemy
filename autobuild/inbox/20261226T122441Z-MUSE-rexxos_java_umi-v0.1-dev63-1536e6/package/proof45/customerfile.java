import org.netrexx.umi.GridUmiJsonWorker;
import org.netrexx.umi.Operate;

/* dev45 proof host: @Operate opt-in. compute carries a value,
   anotherCompute relies on the annotation default, helper is a
   public static method WITHOUT @Operate and must be rejected
   now that the class has opted in. Architecture: Tom Dyer. */
public class customerfile {
    public static void main(String[] args) throws Exception {
        GridUmiJsonWorker.run(customerfile.class);
    }

    @Operate("compute-op")
    public static String compute(String text) throws Exception {
        Operate op = customerfile.class
            .getDeclaredMethod("compute", String.class)
            .getAnnotation(Operate.class);
        return op.value() + ":" + text.length();
    }

    @Operate
    public static String anotherCompute(String a, String b) throws Exception {
        Operate op = customerfile.class
            .getDeclaredMethod("anotherCompute", String.class, String.class)
            .getAnnotation(Operate.class);
        return "[" + op.value() + "]" + a + b;
    }

    public static String helper(String text) {
        return "helper:" + text;
    }
}
