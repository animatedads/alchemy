import java.util.*;
import java.io.*;
public class Nat66 {
 public static String check(String input){
  StringBuilder sb=new StringBuilder();
  String[] sp="a,b,c".split(",");
  sb.append(sp.length).append(',').append(sp[1]).append(',')
    .append(sp instanceof String[]).append(',')
    .append(sp instanceof CharSequence[]).append(',')
    .append(sp instanceof Object[]).append(',')
    .append(sp.getClass().getName()).append(';');
  Object[] oa=sp;
  try{ oa[0]=Integer.valueOf(3); sb.append("no-throw"); }
  catch(ArrayStoreException e){ sb.append("ase"); }
  sb.append(',').append(sp[0]).append(';');
  String[] one="solo".split(",");
  sb.append(one.length).append(',').append(one instanceof String[]).append(';');
  ArrayList<String> list=new ArrayList<String>();
  list.add("x"); list.add("y");
  Object[] lo=list.toArray();
  sb.append(lo.length).append(',').append(lo[0]).append(',')
    .append(lo instanceof Object[]).append(',')
    .append(lo instanceof String[]).append(',')
    .append(lo.getClass().getName()).append(';');
  String[] ls=list.toArray(new String[0]);
  sb.append(ls.length).append(',').append(ls[1]).append(',')
    .append(ls instanceof String[]).append(';');
  String[] big=new String[4]; big[3]="keep";
  String[] filled=list.toArray(big);
  sb.append(filled==big).append(',').append(filled[0]).append(',')
    .append(filled[2]==null).append(';');
  ArrayList raw=new ArrayList(); raw.add("s"); raw.add(Integer.valueOf(7));
  try{ raw.toArray(new String[0]); sb.append("no-throw"); }
  catch(ArrayStoreException e){ sb.append("ase2"); }
  sb.append(';');
  HashMap<String,Integer> map=new HashMap<String,Integer>();
  map.put("k",Integer.valueOf(9));
  Object[] ks=map.keySet().toArray();
  sb.append(ks.length).append(',').append(ks[0]).append(',')
    .append(ks instanceof String[]).append(';');
  String[] kss=map.keySet().toArray(new String[0]);
  sb.append(kss instanceof String[]).append(',').append(kss[0]).append(';');
  char[] ca="hi".toCharArray();
  sb.append(ca.length).append(',').append(ca[0]=='h').append(',')
    .append(ca instanceof char[]).append(',')
    .append(ca.getClass().getName()).append(';');
  byte[] by="AB".getBytes();
  sb.append(by.length).append(',').append(by[0]).append(',')
    .append(by instanceof byte[]).append(',')
    .append(by.getClass().getName()).append(';');
  String[] cp=Arrays.copyOf(sp,5);
  sb.append(cp.length).append(',').append(cp[2]).append(',')
    .append(cp[4]==null).append(',').append(cp instanceof String[]).append(';');
  String[] rg=Arrays.copyOfRange(sp,1,3);
  sb.append(rg.length).append(',').append(rg[0]).append(',')
    .append(rg instanceof String[]).append(';');
  int[] ia=Arrays.copyOf(new int[]{4,5},3);
  sb.append(ia.length).append(',').append(ia[1]).append(',')
    .append(ia instanceof int[]).append(';');
  StackTraceElement[] st=new Exception("e").getStackTrace();
  sb.append(st.length>0).append(',')
    .append(st instanceof StackTraceElement[]).append(',')
    .append(st.getClass().getName()).append(';');
  Throwable[] sup=new Exception("e").getSuppressed();
  sb.append(sup.length).append(',').append(sup instanceof Throwable[]).append(';');
  int[] isa=java.util.stream.IntStream.range(0,3).toArray();
  sb.append(isa.length).append(',').append(isa[2]).append(',')
    .append(isa instanceof int[]).append(';');
  Object[] osa=java.util.stream.Stream.of("p","q").toArray();
  sb.append(osa.length).append(',').append(osa[1]).append(',')
    .append(osa instanceof String[]).append(';');
  ByteArrayOutputStream bos=new ByteArrayOutputStream();
  bos.write(65); bos.write(66);
  byte[] bb=bos.toByteArray();
  sb.append(bb.length).append(',').append(bb[1]).append(',')
    .append(bb instanceof byte[]).append(';');
  byte[] dec=Base64.getDecoder().decode("aGk=");
  sb.append(dec.length).append(',').append(dec[0]).append(',')
    .append(dec instanceof byte[]).append(';');
  return sb.toString();
 }
 public static void main(String[] x){ System.out.println(check("input")); }
}
