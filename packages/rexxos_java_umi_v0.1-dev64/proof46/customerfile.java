import java.lang.annotation.Annotation;
import java.lang.reflect.Field;
import org.netrexx.umi.GridUmiJsonWorker;
import org.netrexx.umi.Operate;

/* dev46 proof host: field and parameter runtime annotations, enum
   annotation element as the real constant. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
public class customerfile {
    @Tag(value = "field-tag", level = Level.HIGH, n = 7)
    public static String labelled = "x";

    public static String plain = "y";

    public static void main(String[] args) throws Exception {
        GridUmiJsonWorker.run(customerfile.class);
    }

    @Operate("compute-op")
    public static String compute(@Tag("param-tag") String text)
            throws Exception {
        Field f = customerfile.class.getDeclaredField("labelled");
        Tag ft = f.getAnnotation(Tag.class);
        Annotation[][] pa = customerfile.class
            .getDeclaredMethod("compute", String.class)
            .getParameterAnnotations();
        Tag pt = (Tag) pa[0][0];
        String enumSame = ft.level() == Level.HIGH ? "same" : "diff";
        return ft.value() + ":" + ft.level().name() + ":" + ft.level().ordinal()
            + ":" + ft.n() + ":" + pt.value() + ":" + pt.level().name()
            + ":" + enumSame + ":" + text.length();
    }

    @Operate
    public static String counts(String a, String b) throws Exception {
        Field plain = customerfile.class.getDeclaredField("plain");
        Annotation[][] pa = customerfile.class
            .getDeclaredMethod("counts", String.class, String.class)
            .getParameterAnnotations();
        int declared = customerfile.class.getDeclaredFields().length;
        String noField = "present";
        try {
            customerfile.class.getDeclaredField("nosuch");
        } catch (NoSuchFieldException e) {
            noField = "nsfe";
        }
        return (plain.isAnnotationPresent(Tag.class) ? "yes" : "no")
            + ":" + pa.length + ":" + pa[0].length + ":" + pa[1].length
            + ":" + declared + ":" + noField
            + ":" + Level.class.isEnum()
            + ":" + Level.class.getEnumConstants().length
            + ":" + Level.valueOf("LOW").name() + a + b;
    }

    public static String helper(String text) {
        return "helper:" + text;
    }
}
