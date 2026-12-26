package org.json;
/* org.json subset (dev62 Map/Collection/wrap/toMap; dev52 fuller) for the grid worker (slot-supplied, not the
   guest): strict parse, duplicate keys refused, insertion-order keys,
   canonical compact ensure_ascii toString -- byte form of Python
   json.dumps(v,ensure_ascii=True,separators=(',',':')) for the value
   kinds the grid contract carries (int/string/array/object/null/bool).
   dev49: guest strings have Java UTF-16 code-unit semantics, so this
   is plain UTF-16 code, same on host and guest, astral included
   (surrogate pairs escape as two unicode escapes, Python ensure_ascii form). */
public class JSONObject {
  public static final Object NULL=new Object();
  String[] keys=new String[8]; Object[] vals=new Object[8]; int[] kind=new int[8]; int n=0;
  public JSONObject(){}
  public JSONObject(String s){ int[] p=new int[1]; Object o=parseValue(s,p); skipWs(s,p);
    if(p[0]!=s.length()) throw new JSONException("Trailing text at "+p[0]);
    if(!(o instanceof JSONObject)) throw new JSONException("A JSONObject text must begin with '{'");
    JSONObject j=(JSONObject)o; keys=j.keys; vals=j.vals; kind=j.kind; n=j.n; }

  /* dev62: Map constructor, wrap, toMap. Keys via toString (real
     org.json requires String keys in effect); values wrap()ed. */
  public JSONObject(java.util.Map<?,?> m){
    if(m!=null) for(java.util.Map.Entry<?,?> e:m.entrySet()){
      Object k=e.getKey(); if(k==null) throw new JSONException("Null key.");
      put(k.toString(),wrap(e.getValue())); } }
  public static Object wrap(Object o){
    if(o==null) return null;
    if(o instanceof JSONObject||o instanceof JSONArray||o==NULL) return o;
    if(o instanceof String||o instanceof Boolean) return o;
    if(o instanceof Double){ double d=((Double)o).doubleValue();
      if(Double.isNaN(d)||Double.isInfinite(d)) return null; return o; }
    if(o instanceof Float){ float f=((Float)o).floatValue();
      if(Float.isNaN(f)||Float.isInfinite(f)) return null; return o; }
    if(o instanceof Number) return o;
    if(o instanceof Character) return o.toString();
    if(o instanceof Enum) return ((Enum<?>)o).name();
    if(o instanceof java.util.Map) return new JSONObject((java.util.Map<?,?>)o);
    if(o instanceof java.util.Collection) return new JSONArray((java.util.Collection<?>)o);
    if(o instanceof Object[]) return new JSONArray((Object[])o);
    if(o instanceof int[]||o instanceof long[]||o instanceof double[]
       ||o instanceof boolean[]||o instanceof byte[]||o instanceof char[]
       ||o instanceof float[]||o instanceof short[]) return new JSONArray(o);
    return o.toString(); }
  public java.util.Map<String,Object> toMap(){
    java.util.HashMap<String,Object> m=new java.util.HashMap<String,Object>();
    for(int i=0;i<n;i++) m.put(keys[i],unwrap(vals[i],kind[i]));
    return m; }
  static Object unwrap(Object o,int kd){
    if(kd==0) return null;
    if(kd==5) return ((JSONArray)o).toList();
    if(kd==6) return ((JSONObject)o).toMap();
    return o; }
  public int length(){return n;}
  int index(String k){ for(int i=0;i<n;i++) if(keys[i].equals(k)) return i; return -1; }
  public boolean has(String k){return index(k)>=0;}
  public Object get(String k){ int i=index(k);
    if(i<0) throw new JSONException("JSONObject[\""+k+"\"] not found."); return vals[i]; }
  public String getString(String k){ int i=index(k);
    if(i<0||kind[i]!=1) throw new JSONException("JSONObject[\""+k+"\"] is not a string.");
    return (String)vals[i]; }
  public long getLong(String k){ int i=index(k);
    if(i<0||kind[i]!=2) throw new JSONException("JSONObject[\""+k+"\"] is not a number.");
    return ((Long)vals[i]).longValue(); }
  public int getInt(String k){ long x=getLong(k);
    if(x!=(int)x) throw new JSONException("JSONObject[\""+k+"\"] is not an int."); return (int)x; }
  public JSONArray getJSONArray(String k){ int i=index(k);
    if(i<0||kind[i]!=5) throw new JSONException("JSONObject[\""+k+"\"] is not a JSONArray.");
    return (JSONArray)vals[i]; }

  static int kindOf(Object o){
    if(o==null||o==NULL) return 0;
    if(o instanceof String) return 1;
    if(o instanceof Long||o instanceof Integer||o instanceof Short||o instanceof Byte) return 2;
    if(o instanceof Double||o instanceof Float) return 3;
    if(o instanceof Boolean) return 4;
    if(o instanceof JSONArray) return 5;
    if(o instanceof JSONObject) return 6;
    return 1; }
  static Object norm(Object o){
    if(o==null) return NULL;
    if(o instanceof Integer) return Long.valueOf(((Integer)o).longValue());
    if(o instanceof Short) return Long.valueOf(((Short)o).longValue());
    if(o instanceof Byte) return Long.valueOf(((Byte)o).longValue());
    if(o instanceof Float) return Double.valueOf(((Float)o).doubleValue());
    if(o instanceof java.util.Map||o instanceof java.util.Collection
       ||o instanceof Object[]||o instanceof int[]||o instanceof long[]
       ||o instanceof double[]||o instanceof boolean[]) return wrap(o);
    if(kindOf(o)==1&&!(o instanceof String)) return o.toString();
    return o; }
  static long numLong(Object o,int kd){ return kd==3?(long)((Double)o).doubleValue():((Long)o).longValue(); }
  static double numDouble(Object o,int kd){ return kd==3?((Double)o).doubleValue():(double)((Long)o).longValue(); }
  public JSONObject(JSONTokener t){ JSONObject j=t.nextJSONObject();
    keys=j.keys; vals=j.vals; kind=j.kind; n=j.n; }
  public boolean isNull(String k){ int i=index(k); return i<0||kind[i]==0; }
  public boolean getBoolean(String k){ int i=index(k);
    if(i<0||kind[i]!=4) throw new JSONException("JSONObject[\""+k+"\"] is not a boolean.");
    return ((Boolean)vals[i]).booleanValue(); }
  public double getDouble(String k){ int i=index(k);
    if(i<0||(kind[i]!=2&&kind[i]!=3)) throw new JSONException("JSONObject[\""+k+"\"] is not a number.");
    return numDouble(vals[i],kind[i]); }
  public JSONObject getJSONObject(String k){ int i=index(k);
    if(i<0||kind[i]!=6) throw new JSONException("JSONObject[\""+k+"\"] is not a JSONObject.");
    return (JSONObject)vals[i]; }
  public Object opt(String k){ int i=index(k); return i<0?null:vals[i]; }
  public String optString(String k){ return optString(k,""); }
  public String optString(String k,String d){ int i=index(k);
    if(i<0||kind[i]==0) return d;
    return kind[i]==1?(String)vals[i]:vals[i].toString(); }
  public int optInt(String k){ return optInt(k,0); }
  public int optInt(String k,int d){ int i=index(k);
    if(i<0||(kind[i]!=2&&kind[i]!=3)) return d;
    return (int)numLong(vals[i],kind[i]); }
  public long optLong(String k){ return optLong(k,0L); }
  public long optLong(String k,long d){ int i=index(k);
    if(i<0||(kind[i]!=2&&kind[i]!=3)) return d;
    return numLong(vals[i],kind[i]); }
  public double optDouble(String k){ return optDouble(k,Double.NaN); }
  public double optDouble(String k,double d){ int i=index(k);
    if(i<0||(kind[i]!=2&&kind[i]!=3)) return d;
    return numDouble(vals[i],kind[i]); }
  public boolean optBoolean(String k){ return optBoolean(k,false); }
  public boolean optBoolean(String k,boolean d){ int i=index(k);
    return (i>=0&&kind[i]==4)?((Boolean)vals[i]).booleanValue():d; }
  public JSONArray optJSONArray(String k){ int i=index(k);
    return (i>=0&&kind[i]==5)?(JSONArray)vals[i]:null; }
  public JSONObject optJSONObject(String k){ int i=index(k);
    return (i>=0&&kind[i]==6)?(JSONObject)vals[i]:null; }
  public java.util.Iterator<String> keys(){
    java.util.ArrayList<String> ks=new java.util.ArrayList<String>();
    for(int i=0;i<n;i++) ks.add(keys[i]);
    return ks.iterator(); }
  public JSONArray names(){ if(n==0) return null;
    JSONArray a=new JSONArray();
    for(int i=0;i<n;i++) a.put(keys[i]); return a; }
  public Object remove(String k){ int i=index(k); if(i<0) return null;
    Object old=vals[i];
    for(int j=i;j<n-1;j++){ keys[j]=keys[j+1]; vals[j]=vals[j+1]; kind[j]=kind[j+1]; }
    n--; keys[n]=null; vals[n]=null; return old; }
  public JSONObject put(String k,boolean v){ return put(k,Boolean.valueOf(v)); }
  public JSONObject put(String k,int v){ return put(k,Long.valueOf(v)); }
  public JSONObject put(String k,long v){ return put(k,Long.valueOf(v)); }
  public JSONObject put(String k,double v){
    if(Double.isNaN(v)||Double.isInfinite(v))
      throw new JSONException("JSON does not allow non-finite numbers.");
    return put(k,Double.valueOf(v)); }
  public JSONObject accumulate(String k,Object o){ int i=index(k);
    if(i<0){ JSONArray a=new JSONArray(); a.put(o); return put(k,a); }
    if(kind[i]==5){ ((JSONArray)vals[i]).put(o); return this; }
    JSONArray a=new JSONArray(); a.addRaw(vals[i],kind[i]); a.put(o);
    vals[i]=a; kind[i]=5; return this; }
  public JSONObject append(String k,Object o){ int i=index(k);
    if(i<0){ JSONArray a=new JSONArray(); a.put(o); return put(k,a); }
    if(kind[i]!=5) throw new JSONException("JSONObject["+k+"] is not a JSONArray.");
    ((JSONArray)vals[i]).put(o); return this; }
  public JSONObject increment(String k){ int i=index(k);
    if(i<0) return put(k,1L);
    if(kind[i]!=2) throw new JSONException("Unable to increment ["+k+"].");
    vals[i]=Long.valueOf(((Long)vals[i]).longValue()+1L); return this; }
  public static String quote(String s){ return quote0(s); }
  static String quote0(String s){ return quoteImpl(s); }
  public String toString(int indent){ return writeIndent(this,6,indent,0); }
  static String writeIndent(Object o,int kd,int indent,int level){
    if(kd==5) return ((JSONArray)o).toString(indent,level);
    if(kd!=6) return write(o,kd);
    JSONObject j=(JSONObject)o;
    if(j.n==0) return "{}";
    StringBuilder b=new StringBuilder("{\n");
    for(int i=0;i<j.n;i++){ if(i>0)b.append(",\n");
      for(int q=0;q<indent*(level+1);q++)b.append(' ');
      b.append(quoteImpl(j.keys[i])).append(": ")
       .append(writeIndent(j.vals[i],j.kind[i],indent,level+1)); }
    b.append('\n');
    for(int q=0;q<indent*level;q++)b.append(' ');
    return b.append('}').toString(); }
  void putRaw(String k,Object o,int kd){ if(index(k)>=0) throw new JSONException("Duplicate key \""+k+"\"");
    if(n==keys.length){ String[] nk=new String[n*2]; Object[] nv=new Object[n*2]; int[] nkd=new int[n*2];
      for(int i=0;i<n;i++){nk[i]=keys[i];nv[i]=vals[i];nkd[i]=kind[i];} keys=nk;vals=nv;kind=nkd; }
    keys[n]=k; vals[n]=o; kind[n]=kd; n++; }
  public JSONObject put(String k,Object o){ if(k==null) throw new JSONException("Null key.");
    o=norm(o); int i=index(k);
    if(i>=0){ vals[i]=o; kind[i]=kindOf(o); return this; }
    putRaw(k,o,kindOf(o)); return this; }
  public String toString(){ return write(this,6); }
  static String write(Object o,int kd){
    if(kd==0) return "null";
    if(kd==1) return quoteImpl((String)o);
    if(kd==5) return o.toString();
    if(kd==6){ JSONObject j=(JSONObject)o; StringBuilder b=new StringBuilder("{");
      for(int i=0;i<j.n;i++){ if(i>0)b.append(',');
        b.append(quoteImpl(j.keys[i])).append(':').append(write(j.vals[i],j.kind[i])); }
      return b.append('}').toString(); }
    return o.toString();
  }
  static String quoteImpl(String s){ StringBuilder b=new StringBuilder("\"");
    int i=0;
    while(i<s.length()){ int c=s.charAt(i);
      if(c=='"'){b.append("\\\"");i++;}
      else if(c=='\\'){b.append("\\\\");i++;}
      else if(c=='\n'){b.append("\\n");i++;}
      else if(c=='\r'){b.append("\\r");i++;}
      else if(c=='\t'){b.append("\\t");i++;}
      else if(c=='\b'){b.append("\\b");i++;}
      else if(c=='\f'){b.append("\\f");i++;}
      else if(c<32||c==127){ appendU(b,c); i++; }
      else if(c<128){ b.append((char)c); i++; }
      else { appendU(b,c); i++; } }
    return b.append('"').toString(); }
  static void appendU(StringBuilder b,int c){ b.append("\\u");
    String h=Integer.toHexString(c); for(int k=h.length();k<4;k++)b.append('0'); b.append(h); }
  static void skipWs(String s,int[] p){ while(p[0]<s.length()){
    char c=s.charAt(p[0]); if(c==' '||c=='\t'||c=='\n'||c=='\r')p[0]++; else return; } }
  static char peek(String s,int[] p){ if(p[0]>=s.length()) throw new JSONException("Unexpected end");
    return s.charAt(p[0]); }
  /* returns value; kind via lastKind[0] */
  static int[] lastKind=new int[1];
  static Object parseValue(String s,int[] p){ skipWs(s,p); char c=peek(s,p);
    if(c=='{'){ p[0]++; JSONObject o=new JSONObject(); skipWs(s,p);
      if(peek(s,p)=='}'){p[0]++;lastKind[0]=6;return o;}
      while(true){ skipWs(s,p); String k=parseString(s,p); skipWs(s,p);
        if(peek(s,p)!=':') throw new JSONException("Expected ':' at "+p[0]); p[0]++;
        Object v=parseValue(s,p); o.putRaw(k,v,lastKind[0]); skipWs(s,p);
        char d=peek(s,p); p[0]++;
        if(d=='}'){lastKind[0]=6;return o;}
        if(d!=',') throw new JSONException("Expected ',' at "+(p[0]-1)); } }
    if(c=='['){ p[0]++; JSONArray a=new JSONArray(); skipWs(s,p);
      if(peek(s,p)==']'){p[0]++;lastKind[0]=5;return a;}
      while(true){ Object v=parseValue(s,p); a.addRaw(v,lastKind[0]); skipWs(s,p);
        char d=peek(s,p); p[0]++;
        if(d==']'){lastKind[0]=5;return a;}
        if(d!=',') throw new JSONException("Expected ',' at "+(p[0]-1)); } }
    if(c=='"'){ lastKind[0]=1; return parseString(s,p); }
    if(s.startsWith("true",p[0])){p[0]+=4;lastKind[0]=4;return Boolean.TRUE;}
    if(s.startsWith("false",p[0])){p[0]+=5;lastKind[0]=4;return Boolean.FALSE;}
    if(s.startsWith("null",p[0])){p[0]+=4;lastKind[0]=0;return NULL;}
    int st=p[0]; if(c=='-')p[0]++;
    while(p[0]<s.length()){ char d=s.charAt(p[0]);
      if((d>='0'&&d<='9')||d=='.'||d=='e'||d=='E'||d=='+'||d=='-')p[0]++; else break; }
    if(st==p[0]) throw new JSONException("Unexpected character at "+p[0]);
    String num=s.substring(st,p[0]);
    boolean isDouble=num.indexOf('.')>=0||num.indexOf('e')>=0||num.indexOf('E')>=0;
    try{ if(isDouble){lastKind[0]=3;return Double.valueOf(Double.parseDouble(num));}
      lastKind[0]=2; return Long.valueOf(Long.parseLong(num)); }
    catch(NumberFormatException e){ throw new JSONException("Bad number "+num); } }
  static String parseString(String s,int[] p){
    if(peek(s,p)!='"') throw new JSONException("Expected string at "+p[0]); p[0]++;
    StringBuilder b=new StringBuilder();
    while(true){ if(p[0]>=s.length()) throw new JSONException("Unterminated string");
      char c=s.charAt(p[0]++);
      if(c=='"') return b.toString();
      if(c=='\\'){ if(p[0]>=s.length()) throw new JSONException("Unterminated escape");
        char e=s.charAt(p[0]++);
        if(e=='"')b.append('"'); else if(e=='\\')b.append('\\');
        else if(e=='/')b.append('/'); else if(e=='b')b.append('\b');
        else if(e=='f')b.append('\f'); else if(e=='n')b.append('\n');
        else if(e=='r')b.append('\r'); else if(e=='t')b.append('\t');
        else if(e=='u'){ if(p[0]+4>s.length()) throw new JSONException("Bad unicode escape");
          int cp=Integer.parseInt(s.substring(p[0],p[0]+4),16); p[0]+=4;
          b.append((char)cp); }
        else throw new JSONException("Bad escape"); }
      else if(c<32) throw new JSONException("Control character in string");
      else b.append(c); } }
}
