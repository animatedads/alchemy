// throws ClassCastException
// then prints [a, c]
import java.util.*;
public class T {
    public static void main(String[] args) {
        ArrayList<String> l = (ArrayList<String>) Arrays.asList("a");
        l.add("c");
        System.out.println(l);
    }
}
