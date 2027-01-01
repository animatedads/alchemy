// dev55 proof cases, host-golden twin of make_regex55.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.regex.*;
public class Re55 {
  public static String check(String input) {
    StringBuilder out = new StringBuilder();
    out.append("A".matches("\\p{Lu}")).append(',');
    out.append("a".matches("\\p{Lu}")).append(',');
    out.append("\u03b1".matches("\\p{L}")).append(',');
    out.append("5".matches("\\pL")).append(',');
    out.append("5".matches("\\PL")).append(',');
    out.append("\u0665".matches("\\p{Nd}")).append(',');
    out.append("\u0665".matches("\\d")).append(',');
    out.append("\u0665".matches("(?U)\\d")).append(',');
    out.append("\u03b1".matches("(?U)\\w")).append(',');
    out.append("\u00a0".matches("(?U)\\s")).append(',');
    out.append(" ".matches("\\p{Zs}")).append(',');
    out.append("\u0301".matches("\\p{Mn}")).append(',');
    out.append("\u20ac".matches("\\p{Sc}")).append(';');
    out.append("\u03b1".matches("\\p{IsGreek}")).append(',');
    out.append("\u03b1".matches("\\p{InGreekandCoptic}")).append(',');
    out.append("\u00e9".matches("\\p{IsLatin}")).append(',');
    out.append("\u4e2d".matches("\\p{IsHan}")).append(',');
    out.append("a".matches("\\p{Alpha}")).append(',');
    out.append("\u0665".matches("\\p{Digit}")).append(',');
    out.append("\u0665".matches("(?U)\\p{Digit}")).append(',');
    out.append(" ".matches("\\p{IsWhite_Space}")).append(',');
    out.append("\u00a0".matches("\\p{IsWhite_Space}")).append(';');
    out.append("c".matches("[a-z&&[^e]]")).append(',');
    out.append("e".matches("[a-z&&[^e]]")).append(',');
    out.append("b".matches("[[a][b]]")).append(',');
    out.append("d".matches("[^a-c&&b]")).append(',');
    out.append("b".matches("[^a-c&&b]")).append(',');
    out.append("a".matches("[\\p{L}&&[^b]]")).append(',');
    out.append("b".matches("[\\p{L}&&[^b]]")).append(',');
    out.append("b".matches("[a-z&&[b-d]]")).append(',');
    out.append("e".matches("[a-z&&[b-d]]")).append(';');
    out.append("ab".matches("(?x)a b # comment\n")).append(',');
    out.append("a b".matches("(?x)a\\ b")).append(',');
    out.append("b".matches("(?x)[a b]")).append(',');
    out.append(" ".matches("(?x)[a b]")).append(',');
    out.append("ab ".matches("a(?x) b (?-x) ")).append(',');
    out.append("a b".matches("(?x)a(?-x: )b")).append(',');
    out.append("a+b".matches("\\Qa+b\\E")).append(',');
    out.append("aab".matches("\\Qa+b\\E")).append(',');
    out.append("a b".matches("(?x)\\Qa b\\E")).append(';');
    out.append("B".matches("a|(?i)b|c")).append(',');
    out.append("C".matches("a|(?i)b|c")).append(',');
    out.append("B".matches("(?i)a|b")).append(',');
    out.append("\r".matches("(?d).")).append(',');
    out.append("\n".matches("(?d).")).append(',');
    out.append(Pattern.compile("a b", Pattern.COMMENTS).matcher("ab").matches()).append(',');
    out.append(Pattern.compile("\\d", Pattern.UNICODE_CHARACTER_CLASS).matcher("\u0665").matches()).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
