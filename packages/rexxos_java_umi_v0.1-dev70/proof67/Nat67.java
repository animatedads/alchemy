import java.lang.annotation.*;
import java.lang.reflect.*;
import java.security.SecureRandom;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/* dev67 proof: annotation/reflection arrays are typed, Stream
   toArray(generator) is honoured. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
public class Nat67 {
 @Retention(RetentionPolicy.RUNTIME)
 @Target({ElementType.TYPE, ElementType.METHOD, ElementType.PARAMETER,
          ElementType.FIELD})
 public @interface Sub { String v(); }

 @Retention(RetentionPolicy.RUNTIME)
 @Target({ElementType.TYPE, ElementType.METHOD, ElementType.PARAMETER,
          ElementType.FIELD})
 public @interface Tag {
  String[] names();
  int[] nums() default {};
  Class<?>[] types() default {};
  Kind[] kinds() default {};
  Sub[] subs() default {};
  String[] empty() default {};
  long[] longs() default {5L, -6L};
  boolean[] flags() default {true, false};
  char[] chars() default {'x'};
  double[] doubles() default {1.5};
  float[] floats() default {2.5f};
  byte[] bytes() default {7};
  short[] shorts() default {9};
 }

 public enum Kind { A, B }

 @Tag(names = {"a", "b"}, nums = {3, 4},
      types = {String.class, Integer.class}, kinds = {Kind.B},
      subs = {@Sub(v = "s")})
 public static class Holder {
  public int field;
  public void meth(@Tag(names = {"p"}) String s, int i) { }
 }

 static int genSize = -1;

 public static String check(String input) throws Exception {
  StringBuilder sb = new StringBuilder();
  Tag t = Holder.class.getAnnotation(Tag.class);
  String[] names = t.names();
  sb.append(names.length).append(',').append(names[1]).append(',')
    .append(names instanceof String[]).append(',')
    .append(names instanceof CharSequence[]).append(',')
    .append(names.getClass().getName()).append(';');
  Object[] view = names;
  try { view[0] = Integer.valueOf(3); sb.append("no-throw"); }
  catch (ArrayStoreException e) { sb.append("ase"); }
  sb.append(',').append(names[0]).append(';');
  int[] nums = t.nums();
  sb.append(nums.length).append(',').append(nums[0] + nums[1]).append(',')
    .append(nums instanceof int[]).append(',')
    .append(nums.getClass().getName()).append(';');
  Class<?>[] types = t.types();
  sb.append(types.length).append(',').append(types[0].getName()).append(',')
    .append(types instanceof Class[]).append(',')
    .append(types.getClass().getName()).append(';');
  Kind[] kinds = t.kinds();
  sb.append(kinds.length).append(',').append(kinds[0] == Kind.B).append(',')
    .append(kinds instanceof Kind[]).append(',')
    .append(kinds.getClass().getName()).append(';');
  Sub[] subs = t.subs();
  sb.append(subs.length).append(',').append(subs[0].v()).append(',')
    .append(subs instanceof Sub[]).append(',')
    .append(subs.getClass().getName()).append(';');
  String[] empty = t.empty();
  sb.append(empty.length).append(',')
    .append(empty instanceof String[]).append(',')
    .append(empty.getClass().getName()).append(';');
  long[] longs = t.longs();
  sb.append(longs.length).append(',').append(longs[0]).append(',')
    .append(longs[1]).append(',').append(longs instanceof long[]).append(';');
  boolean[] flags = t.flags();
  sb.append(flags.length).append(',').append(flags[0]).append(',')
    .append(flags[1]).append(',').append(flags instanceof boolean[]).append(';');
  char[] chars = t.chars();
  sb.append(chars.length).append(',').append(chars[0] == 'x').append(',')
    .append(chars instanceof char[]).append(';');
  double[] doubles = t.doubles();
  sb.append(doubles.length).append(',').append(doubles[0] == 1.5).append(',')
    .append(doubles instanceof double[]).append(';');
  float[] floats = t.floats();
  sb.append(floats.length).append(',').append(floats[0] == 2.5f).append(',')
    .append(floats instanceof float[]).append(';');
  byte[] bytes = t.bytes();
  sb.append(bytes.length).append(',').append(bytes[0]).append(',')
    .append(bytes instanceof byte[]).append(';');
  short[] shorts = t.shorts();
  sb.append(shorts.length).append(',').append(shorts[0]).append(',')
    .append(shorts instanceof short[]).append(';');
  Annotation[] anns = Holder.class.getAnnotations();
  sb.append(anns.length).append(',')
    .append(anns instanceof Annotation[]).append(',')
    .append(anns.getClass().getName()).append(',')
    .append(anns[0].annotationType().getName()).append(';');
  Method meth = Holder.class.getDeclaredMethod("meth", String.class, int.class);
  Annotation[][] pa = meth.getParameterAnnotations();
  sb.append(pa.length).append(',').append(pa[0].length).append(',')
    .append(pa[1].length).append(',')
    .append(pa instanceof Annotation[][]).append(',')
    .append(pa[0] instanceof Annotation[]).append(',')
    .append(pa.getClass().getName()).append(';');
  Method[] methods = Holder.class.getDeclaredMethods();
  sb.append(methods instanceof Method[]).append(',')
    .append(methods.getClass().getName()).append(';');
  Field[] fields = Holder.class.getDeclaredFields();
  sb.append(fields.length).append(',')
    .append(fields instanceof Field[]).append(',')
    .append(fields.getClass().getName()).append(';');
  Class<?>[] ptypes = meth.getParameterTypes();
  sb.append(ptypes.length).append(',').append(ptypes[0].getName()).append(',')
    .append(ptypes instanceof Class[]).append(';');
  Kind[] consts = Kind.class.getEnumConstants();
  sb.append(consts.length).append(',').append(consts[1] == Kind.B).append(',')
    .append(consts instanceof Kind[]).append(',')
    .append(consts.getClass().getName()).append(';');
  String[] gen = java.util.stream.Stream.of("p", "q").toArray(String[]::new);
  sb.append(gen.length).append(',').append(gen[1]).append(',')
    .append(gen instanceof String[]).append(',')
    .append(gen.getClass().getName()).append(';');
  String[] gen2 = java.util.stream.Stream.of("p", "q")
      .toArray(n -> { genSize = n; return new String[n]; });
  sb.append(genSize).append(',').append(gen2[0]).append(',')
    .append(gen2 instanceof String[]).append(';');
  try {
   java.util.stream.Stream.of("p", "q").toArray(n -> new String[n + 1]);
   sb.append("no-throw");
  } catch (IllegalStateException e) { sb.append("ise-big"); }
  sb.append(';');
  try {
   String[] small = java.util.stream.Stream.of("p", "q")
       .toArray(n -> new String[0]);
   sb.append(small.length).append(',').append(small[1]).append(',')
     .append(small instanceof String[]);
  } catch (IllegalStateException e) { sb.append("ise-small"); }
  sb.append(';');
  char[] tc = Character.toChars(0x1F600);
  sb.append(tc.length).append(',').append(tc instanceof char[]).append(',')
    .append(tc.getClass().getName()).append(';');
  byte[] seed = new SecureRandom().generateSeed(4);
  sb.append(seed.length).append(',').append(seed instanceof byte[]).append(',')
    .append(seed.getClass().getName()).append(';');
  Mac mac = Mac.getInstance("HmacSHA256");
  mac.init(new SecretKeySpec("key".getBytes(), "HmacSHA256"));
  byte[] tag = mac.doFinal("data".getBytes());
  sb.append(tag.length).append(',').append(tag instanceof byte[]).append(';');
  return sb.toString();
 }
 public static void main(String[] x) throws Exception {
  System.out.println(check("input"));
 }
}
