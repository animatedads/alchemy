package org.json;
/* Minimal org.json subset for the grid worker (slot-supplied, not the
   guest): strict parse, duplicate keys refused, insertion-order keys,
   canonical compact ensure_ascii toString -- byte form of Python
   json.dumps(v,ensure_ascii=True,separators=(',',':')) for the value
   kinds the grid contract carries (int/string/array/object/null/bool).
   Guest note: guest JString is bytes; a unicode escape above ASCII is
   stored as its UTF-8 bytes and re-escaped on write, so canonical form
   round-trips. Host JVM strings are UTF-16; same source, same canonical
   output for BMP text. */
public class JSONObject {
  public static final Object NULL=new Object();
  String[] keys=new String[8]; Object[] vals=new Object[8]; int[] kind=new int[8]; int n=0;
  public JSONObject(){}
  public JSONObject(String s){ int[] p=new int[1]; Object o=parseValue(s,p); skipWs(s,p);
    if(p[0]!=s.length()) throw new JSONException("Trailing text at "+p[0]);
    if(!(o instanceof JSONObject)) throw new JSONException("A JSONObject text must begin with '{'");
    JSONObject j=(JSONObject)o; keys=j.keys; vals=j.vals; kind=j.kind; n=j.n; }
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
  void putRaw(String k,Object o,int kd){ if(index(k)>=0) throw new JSONException("Duplicate key \""+k+"\"");
    if(n==keys.length){ String[] nk=new String[n*2]; Object[] nv=new Object[n*2]; int[] nkd=new int[n*2];
      for(int i=0;i<n;i++){nk[i]=keys[i];nv[i]=vals[i];nkd[i]=kind[i];} keys=nk;vals=nv;kind=nkd; }
    keys[n]=k; vals[n]=o; kind[n]=kd; n++; }
  public JSONObject put(String k,Object o){ int i=index(k);
    if(i>=0){ vals[i]=o; kind[i]=1; return this; }
    putRaw(k,o,1); return this; }
  public String toString(){ return write(this,6); }
  static String write(Object o,int kd){
    if(kd==0) return "null";
    if(kd==1) return quote((String)o);
    if(kd==5) return o.toString();
    if(kd==6){ JSONObject j=(JSONObject)o; StringBuilder b=new StringBuilder("{");
      for(int i=0;i<j.n;i++){ if(i>0)b.append(',');
        b.append(quote(j.keys[i])).append(':').append(write(j.vals[i],j.kind[i])); }
      return b.append('}').toString(); }
    return o.toString();
  }
  static String quote(String s){ StringBuilder b=new StringBuilder("\"");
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
      else if(c<2048 && i+1<s.length() && (s.charAt(i+1)&0xC0)==0x80 && c>=0xC0){
        /* guest UTF-8 bytes in a byte-string: decode 2-byte sequence */
        appendU(b,((c&0x1F)<<6)|(s.charAt(i+1)&0x3F)); i+=2; }
      else if(c>=0xE0 && c<0xF0 && i+2<s.length() && (s.charAt(i+1)&0xC0)==0x80 && (s.charAt(i+2)&0xC0)==0x80){
        appendU(b,((c&0x0F)<<12)|((s.charAt(i+1)&0x3F)<<6)|(s.charAt(i+2)&0x3F)); i+=3; }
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
          if(cp<128) b.append((char)cp);
          else if(cp<2048){ b.append((char)(0xC0|(cp>>6))); b.append((char)(0x80|(cp&0x3F))); }
          else { b.append((char)(0xE0|(cp>>12))); b.append((char)(0x80|((cp>>6)&0x3F)));
                 b.append((char)(0x80|(cp&0x3F))); } }
        else throw new JSONException("Bad escape"); }
      else if(c<32) throw new JSONException("Control character in string");
      else b.append(c); } }
}
