import java.math.*;
import java.util.concurrent.atomic.*;
public class Num64 {
 static String num(Number n){
  return n.intValue()+","+n.longValue()+","+n.byteValue()+","+n.shortValue()+","+
         (int)(n.doubleValue()*100)+","+(int)(n.floatValue()*100);}
 public static String check(String input){
  StringBuilder sb=new StringBuilder();
  sb.append(num(Integer.valueOf(300))).append(';');
  sb.append(num(Long.valueOf(-1234567890123L))).append(';');
  sb.append(num(Double.valueOf(300.9))).append(';');
  sb.append(num(Float.valueOf(2.5f))).append(';');
  sb.append(num(new BigInteger("12345678901234567890"))).append(';');
  sb.append(num(new BigDecimal("-12.75"))).append(';');
  sb.append(num(new AtomicInteger(70000))).append(';');
  sb.append(num(new AtomicLong(-5))).append(';');
  sb.append(Integer.valueOf(3).doubleValue()==3.0).append(',');
  sb.append(new Double(1.5).byteValue()).append(',');
  sb.append(Double.valueOf("2.25").doubleValue()==2.25).append(',');
  sb.append(new Float(0.5f).intValue()).append(';');
  String[] sa=new String[2]; sa[0]="x";
  Object[] oa=sa;
  sb.append(oa instanceof String[]).append(',');
  sb.append(oa instanceof Integer[]).append(',');
  sb.append(sa instanceof CharSequence[]).append(',');
  sb.append(sa instanceof Object[]).append(',');
  Integer[] ia=new Integer[1];
  sb.append(ia instanceof Number[]).append(',');
  sb.append(ia instanceof Object[]).append(',');
  Object o=ia;
  sb.append(o instanceof Cloneable).append(',');
  int[] pa=new int[2];
  Object po=pa;
  sb.append(po instanceof int[]).append(',');
  sb.append(po instanceof Object[]).append(',');
  String[][] ss=new String[1][];
  Object so=ss;
  sb.append(so instanceof String[][]).append(',');
  sb.append(so instanceof Object[]).append(',');
  sb.append(so instanceof String[]).append(';');
  try{ oa[1]=Integer.valueOf(7); sb.append("no-throw"); }
  catch(ArrayStoreException e){ sb.append("ase"); }
  sb.append(',').append(oa[1]==null).append(';');
  try{ Integer[] bad=(Integer[])(Object)sa; sb.append("no-throw"); }
  catch(ClassCastException e){ sb.append("cce"); }
  sb.append(';');
  sb.append(sa.getClass().getComponentType().getName()).append(',');
  sb.append(pa.getClass().isArray()).append(',');
  sb.append(String.class.getComponentType()==null).append(';');
  sb.append(Double.isNaN(1.25)).append(',').append(Double.isNaN(Double.NaN)).append(',')
    .append(Float.isInfinite(Float.POSITIVE_INFINITY));
  return sb.toString();
 }
 public static void main(String[] a){ System.out.println(check("input")); }
}
