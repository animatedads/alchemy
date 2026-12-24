// dev53 proof cases, host-golden twin of make_regex53.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.regex.*;
public class Re53 {
  public static String check(String input) {
    StringBuilder out = new StringBuilder();
    out.append("foobar".matches("foo(?=bar)bar")).append(',');
    out.append("foobaz".matches("foo(?=bar)baz")).append(',');
    out.append("foobaz".matches("foo(?!bar)baz")).append(',');
    out.append("foobar".matches("foo(?!bar)bar")).append(';');
    out.append("foobar".replaceAll("(?<=foo)bar", "X")).append(',');
    out.append("xbar".replaceAll("(?<=foo)bar", "X")).append(',');
    out.append("foobar".replaceAll("(?<!foo)bar", "X")).append(',');
    out.append("xbar".replaceAll("(?<!foo)bar", "X")).append(';');
    out.append("abcabc".matches("(abc)\\1")).append(',');
    out.append("abcabd".matches("(abc)\\1")).append(',');
    out.append("ababab".matches("(ab)+\\1")).append(',');
    out.append("ABab".matches("(?i)(ab)\\1")).append(',');
    out.append("b".matches("(a)?b\\1")).append(';');
    out.append("cat scatter cat".replaceAll("\\bcat\\b", "dog")).append(',');
    out.append("scatter".replaceAll("s\\Bcat", "X")).append(',');
    out.append("\u03b1".matches("\\b\u03b1\\b")).append(';');
    Matcher m = Pattern.compile("(?=(a+))a").matcher("aaa");
    out.append(m.find()).append(',').append(m.group()).append(',')
       .append(m.group(1)).append(',').append(m.end()).append(';');
    out.append("aaaa".matches("(a)\\1+")).append(',');
    out.append("aaa".matches("(a)\\1{2}")).append(',');
    out.append("aba".matches("(a)?b\\1")).append(',');
    out.append("foobar".matches("(foo(?=bar))bar")).append(';');
    out.append("a".matches("(a)\\1")).append(',');
    out.append("a1b2".replaceAll("\\w(?=\\d)", "X")).append(',');
    out.append("foobar".matches("foo(?=b(?=a))bar")).append(',');
    out.append("aa".matches("(a)\\1")).append(',');
    out.append("foobar".matches("foo(?=bar)")).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
