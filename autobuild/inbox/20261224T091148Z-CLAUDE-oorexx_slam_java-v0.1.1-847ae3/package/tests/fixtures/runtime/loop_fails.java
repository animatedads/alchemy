// throws ArrayIndexOutOfBoundsException
// then prints 60.0
import java.util.*;
public class T {
    public static void main(String[] args) {
        double[] p = {10, 20, 30}; double t = 0;
        for (int i = 0; i <= p.length; i++) { t += p[i]; }
        System.out.println(t);
    }
}
