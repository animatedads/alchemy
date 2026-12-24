// throws ClassCastException
// then prints [k]
import java.util.*;
public class T {
    public static void main(String[] args) {
        Map<String, Integer> m = new HashMap<>(Map.of("k", 1));
        HashSet<String> s = (HashSet<String>) m.keySet();
        System.out.println(s);
    }
}
