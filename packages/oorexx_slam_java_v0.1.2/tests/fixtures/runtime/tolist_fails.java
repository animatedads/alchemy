// throws ClassCastException
// then prints [2]
import java.util.*;
public class T {
    public static void main(String[] args) {
        ArrayList<Integer> s = (ArrayList<Integer>) List.of(1, 2).stream().filter(x -> x > 1).toList();
        System.out.println(s);
    }
}
