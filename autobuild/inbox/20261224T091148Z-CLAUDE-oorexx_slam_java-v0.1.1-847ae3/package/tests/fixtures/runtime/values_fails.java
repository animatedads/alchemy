// throws ClassCastException
// then prints [1]
import java.util.*;
public class T {
    public static void main(String[] args) {
        Map<String, Integer> m = new HashMap<>(Map.of("k", 1));
        List<Integer> v = (List<Integer>) m.values();
        System.out.println(v);
    }
}
