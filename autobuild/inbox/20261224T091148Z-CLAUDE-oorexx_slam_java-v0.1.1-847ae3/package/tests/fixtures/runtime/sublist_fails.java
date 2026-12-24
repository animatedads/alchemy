// throws ClassCastException
// then prints [a]
import java.util.*;
public class T {
    public static void main(String[] args) {
        List<String> l = new ArrayList<>(List.of("a", "b"));
        ArrayList<String> s = (ArrayList<String>) l.subList(0, 1);
        System.out.println(s);
    }
}
