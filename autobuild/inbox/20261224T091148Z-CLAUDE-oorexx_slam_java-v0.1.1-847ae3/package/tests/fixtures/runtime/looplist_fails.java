// throws IndexOutOfBoundsException
// then prints ab
import java.util.*;
public class T {
    public static void main(String[] args) {
        List<String> l = List.of("a", "b"); String s = "";
        for (int i = 0; i <= l.size(); i++) { s += l.get(i); }
        System.out.println(s);
    }
}
