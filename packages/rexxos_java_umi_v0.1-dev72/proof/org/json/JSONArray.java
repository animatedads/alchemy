package org.json;
/* org.json subset (dev62 Collection/array/toList; dev52 fuller), guest-friendly (arrays only):
   canonical compact ensure_ascii toString. Kind tags parallel values:
   0 null 1 string 2 long 3 double 4 bool 5 array 6 object. */
public class JSONArray {
  Object[] v=new Object[8]; int[] kind=new int[8]; int n=0;
  public JSONArray(){}
  public JSONArray(String s){ int[] p=new int[1];
    Object o=JSONObject.parseValue(s,p); JSONObject.skipWs(s,p);
    if(p[0]!=s.length()) throw new JSONException("Trailing text at "+p[0]);
    if(!(o instanceof JSONArray)) throw new JSONException("A JSONArray text must begin with '['");
    JSONArray a=(JSONArray)o; v=a.v; kind=a.kind; n=a.n; }
  public JSONArray(JSONTokener t){ JSONArray a=t.nextJSONArray();
    v=a.v; kind=a.kind; n=a.n; }

  /* dev62: Collection and array constructors, toList. */
  public JSONArray(java.util.Collection<?> c){
    if(c!=null) for(Object o:c) put(JSONObject.wrap(o)); }
  public JSONArray(Object[] a){
    if(a!=null) for(int i=0;i<a.length;i++) put(JSONObject.wrap(a[i])); }
  public JSONArray(Object a){
    if(a instanceof Object[]){ Object[] x=(Object[])a;
      for(int i=0;i<x.length;i++) put(JSONObject.wrap(x[i])); }
    else if(a instanceof int[]){ int[] x=(int[])a;
      for(int i=0;i<x.length;i++) put(x[i]); }
    else if(a instanceof long[]){ long[] x=(long[])a;
      for(int i=0;i<x.length;i++) put(x[i]); }
    else if(a instanceof double[]){ double[] x=(double[])a;
      for(int i=0;i<x.length;i++) put(x[i]); }
    else if(a instanceof boolean[]){ boolean[] x=(boolean[])a;
      for(int i=0;i<x.length;i++) put(x[i]); }
    else if(a instanceof byte[]){ byte[] x=(byte[])a;
      for(int i=0;i<x.length;i++) put((int)x[i]); }
    else if(a instanceof char[]){ char[] x=(char[])a;
      for(int i=0;i<x.length;i++) put(String.valueOf(x[i])); }
    else if(a instanceof float[]){ float[] x=(float[])a;
      for(int i=0;i<x.length;i++) put((double)x[i]); }
    else if(a instanceof short[]){ short[] x=(short[])a;
      for(int i=0;i<x.length;i++) put((int)x[i]); }
    else throw new JSONException("JSONArray initial value should be a string or collection or array."); }
  public java.util.List<Object> toList(){
    java.util.ArrayList<Object> l=new java.util.ArrayList<Object>();
    for(int i=0;i<n;i++) l.add(JSONObject.unwrap(v[i],kind[i]));
    return l; }
  void addRaw(Object o,int k){ if(n==v.length){ Object[] nv=new Object[n*2]; int[] nk=new int[n*2];
      for(int i=0;i<n;i++){nv[i]=v[i];nk[i]=kind[i];} v=nv; kind=nk; }
    v[n]=o; kind[n]=k; n++; }
  public int length(){return n;}
  public Object get(int i){ if(i<0||i>=n) throw new JSONException("JSONArray["+i+"] not found."); return v[i]; }
  int kindAt(int i){return kind[i];}
  public boolean isNull(int i){ return i<0||i>=n||kind[i]==0; }
  public String getString(int i){ if(i<0||i>=n||kind[i]!=1)
      throw new JSONException("JSONArray["+i+"] is not a string."); return (String)v[i]; }
  public int getInt(int i){ long x=getLong(i);
    if(x!=(int)x) throw new JSONException("JSONArray["+i+"] is not an int."); return (int)x; }
  public long getLong(int i){ if(i<0||i>=n||kind[i]!=2)
      throw new JSONException("JSONArray["+i+"] is not a number."); return ((Long)v[i]).longValue(); }
  public double getDouble(int i){ if(i<0||i>=n||(kind[i]!=2&&kind[i]!=3))
      throw new JSONException("JSONArray["+i+"] is not a number."); return JSONObject.numDouble(v[i],kind[i]); }
  public boolean getBoolean(int i){ if(i<0||i>=n||kind[i]!=4)
      throw new JSONException("JSONArray["+i+"] is not a boolean."); return ((Boolean)v[i]).booleanValue(); }
  public JSONArray getJSONArray(int i){ if(i<0||i>=n||kind[i]!=5)
      throw new JSONException("JSONArray["+i+"] is not a JSONArray."); return (JSONArray)v[i]; }
  public JSONObject getJSONObject(int i){ if(i<0||i>=n||kind[i]!=6)
      throw new JSONException("JSONArray["+i+"] is not a JSONObject."); return (JSONObject)v[i]; }
  public Object opt(int i){ return (i<0||i>=n)?null:v[i]; }
  public String optString(int i){ return optString(i,""); }
  public String optString(int i,String d){ if(i<0||i>=n||kind[i]==0) return d;
    return kind[i]==1?(String)v[i]:v[i].toString(); }
  public int optInt(int i){ return optInt(i,0); }
  public int optInt(int i,int d){ return (i>=0&&i<n&&(kind[i]==2||kind[i]==3))?
    (int)JSONObject.numLong(v[i],kind[i]):d; }
  public long optLong(int i){ return optLong(i,0L); }
  public long optLong(int i,long d){ return (i>=0&&i<n&&(kind[i]==2||kind[i]==3))?
    JSONObject.numLong(v[i],kind[i]):d; }
  public double optDouble(int i){ return optDouble(i,Double.NaN); }
  public double optDouble(int i,double d){ return (i>=0&&i<n&&(kind[i]==2||kind[i]==3))?
    JSONObject.numDouble(v[i],kind[i]):d; }
  public boolean optBoolean(int i){ return optBoolean(i,false); }
  public boolean optBoolean(int i,boolean d){ return (i>=0&&i<n&&kind[i]==4)?
    ((Boolean)v[i]).booleanValue():d; }
  public JSONArray optJSONArray(int i){ return (i>=0&&i<n&&kind[i]==5)?(JSONArray)v[i]:null; }
  public JSONObject optJSONObject(int i){ return (i>=0&&i<n&&kind[i]==6)?(JSONObject)v[i]:null; }
  public JSONArray put(Object o){ o=JSONObject.norm(o); addRaw(o,JSONObject.kindOf(o)); return this; }
  public JSONArray put(boolean x){ return put(Boolean.valueOf(x)); }
  public JSONArray put(int x){ return put(Long.valueOf(x)); }
  public JSONArray put(long x){ return put(Long.valueOf(x)); }
  public JSONArray put(double x){
    if(Double.isNaN(x)||Double.isInfinite(x))
      throw new JSONException("JSON does not allow non-finite numbers.");
    return put(Double.valueOf(x)); }
  public JSONArray put(int i,Object o){ if(i<0) throw new JSONException("JSONArray["+i+"] not found.");
    while(n<=i) addRaw(JSONObject.NULL,0);
    o=JSONObject.norm(o); v[i]=o; kind[i]=JSONObject.kindOf(o); return this; }
  public Object remove(int i){ if(i<0||i>=n) return null;
    Object old=v[i];
    for(int j=i;j<n-1;j++){ v[j]=v[j+1]; kind[j]=kind[j+1]; }
    n--; v[n]=null; return old; }
  public String join(String sep){ StringBuilder b=new StringBuilder();
    for(int i=0;i<n;i++){ if(i>0)b.append(sep);
      b.append(kind[i]==1?(String)v[i]:JSONObject.write(v[i],kind[i])); }
    return b.toString(); }
  public String toString(){ StringBuilder b=new StringBuilder("[");
    for(int i=0;i<n;i++){ if(i>0)b.append(','); b.append(JSONObject.write(v[i],kind[i])); }
    return b.append(']').toString(); }
  public String toString(int indent){ return toString(indent,0); }
  String toString(int indent,int level){ if(n==0) return "[]";
    StringBuilder b=new StringBuilder("[\n");
    for(int i=0;i<n;i++){ if(i>0)b.append(",\n");
      for(int q=0;q<indent*(level+1);q++)b.append(' ');
      b.append(JSONObject.writeIndent(v[i],kind[i],indent,level+1)); }
    b.append('\n');
    for(int q=0;q<indent*level;q++)b.append(' ');
    return b.append(']').toString(); }
}
