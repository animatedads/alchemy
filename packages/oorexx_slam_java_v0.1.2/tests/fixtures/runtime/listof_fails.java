// throws ClassCastException
// then prints [1]
import java.util.*;
public class T {
    public static void main(String[] args) {
        ArrayList<Integer> l = (ArrayList<Integer>) List.of(1);
        System.out.println(l);
    }
}
