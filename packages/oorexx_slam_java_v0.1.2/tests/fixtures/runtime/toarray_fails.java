// throws ClassCastException
// then prints 2
import java.util.*;
public class T {
    public static void main(String[] args) {
        List<String> l = new ArrayList<>(List.of("a", "b"));
        String[] a = (String[]) l.toArray();
        System.out.println(a.length);
    }
}
