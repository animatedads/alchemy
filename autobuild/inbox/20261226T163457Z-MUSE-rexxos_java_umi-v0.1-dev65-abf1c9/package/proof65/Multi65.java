public class Multi65 {
 public static String check(String input){
  StringBuilder sb=new StringBuilder();
  int[][] a=new int[2][3];
  sb.append(a.length).append(',').append(a[0].length).append(',').append(a[1].length).append(';');
  a[0][1]=7; a[1][2]=9;
  sb.append(a[0][1]).append(',').append(a[1][2]).append(',').append(a[0][2]).append(';');
  sb.append(a[0]==a[1]).append(',').append(a instanceof int[][]).append(',')
    .append(a instanceof Object[]).append(',').append(a[0] instanceof int[]).append(';');
  String[][] s=new String[2][2];
  s[1][0]="hi";
  sb.append(s[1][0]).append(',').append(s[0][1]==null).append(',')
    .append(s instanceof String[][]).append(',').append(s instanceof CharSequence[][]).append(';');
  Object[] oa=s;
  try{ oa[0]=new Integer[2]; sb.append("no-throw"); }
  catch(ArrayStoreException e){ sb.append("ase"); }
  sb.append(',').append(s[0].length).append(';');
  int[][][] c=new int[2][2][2];
  c[1][0][1]=42;
  sb.append(c[1][0][1]).append(',').append(c.length).append(',').append(c[0][1].length).append(';');
  String[][] rag=new String[3][];
  sb.append(rag.length).append(',').append(rag[0]==null).append(',').append(rag[2]==null).append(';');
  rag[1]=new String[1]; rag[1][0]="r";
  sb.append(rag[1][0]).append(',').append(rag[1].length).append(';');
  long[][] l=new long[1][2]; l[0][1]=1234567890123L;
  sb.append(l[0][1]).append(';');
  double[][] d=new double[2][1]; d[1][0]=2.5;
  sb.append(d[1][0]==2.5).append(',').append(d[0][0]==0.0).append(';');
  byte[][] b=new byte[1][3]; b[0][2]=5;
  sb.append(b[0][2]).append(',').append(b instanceof byte[][]).append(';');
  try{ int[][] bad=new int[2][-1]; sb.append("no-throw"); }
  catch(NegativeArraySizeException e){ sb.append("nase"); }
  sb.append(';');
  try{ int[][] bad2=new int[-1][2]; sb.append("no-throw"); }
  catch(NegativeArraySizeException e){ sb.append("nase2"); }
  sb.append(';');
  sb.append(a.getClass().getName()).append(',').append(s.getClass().getName()).append(',')
    .append(a[0].getClass().getName()).append(';');
  int[][] z=new int[0][3];
  sb.append(z.length).append(';');
  Integer[][] ii=new Integer[1][1]; ii[0][0]=Integer.valueOf(11);
  Number[][] nn=ii;
  sb.append(nn[0][0].intValue()).append(',').append(nn instanceof Number[][]).append(';');
  return sb.toString();
 }
 public static void main(String[] x){ System.out.println(check("input")); }
}
