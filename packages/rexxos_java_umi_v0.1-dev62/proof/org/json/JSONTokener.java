package org.json;
/* dev52 JSONTokener basics over the subset parser. */
public class JSONTokener {
  private final String s; private int pos;
  public JSONTokener(String s){ this.s=s==null?"":s; }
  public boolean more(){ int[] p=new int[]{pos}; JSONObject.skipWs(s,p); return p[0]<s.length(); }
  public char next(){ return pos<s.length()?s.charAt(pos++):0; }
  public char nextClean(){ int[] p=new int[]{pos}; JSONObject.skipWs(s,p); pos=p[0];
    return next(); }
  public char next(char c){ char n=nextClean();
    if(n!=c) throw syntaxError("Expected '"+c+"' and instead saw '"+n+"'.");
    return n; }
  public void back(){ if(pos>0) pos--; }
  public String nextString(char quote){ if(quote!='"'&&quote!='\'')
      throw syntaxError("Quote must be ' or \"");
    StringBuilder b=new StringBuilder();
    while(pos<s.length()){ char c=s.charAt(pos++);
      if(c==quote) return b.toString();
      if(c=='\\'&&pos<s.length()){ char e=s.charAt(pos++);
        if(e=='n')b.append('\n'); else if(e=='r')b.append('\r');
        else if(e=='t')b.append('\t'); else if(e=='b')b.append('\b');
        else if(e=='f')b.append('\f');
        else if(e=='u'&&pos+4<=s.length()){
          b.append((char)Integer.parseInt(s.substring(pos,pos+4),16)); pos+=4; }
        else b.append(e); }
      else b.append(c); }
    throw syntaxError("Unterminated string"); }
  public Object nextValue(){ int[] p=new int[]{pos};
    Object o=JSONObject.parseValue(s,p); pos=p[0]; return o; }
  public JSONObject nextJSONObject(){ Object o=nextValue();
    if(!(o instanceof JSONObject)) throw syntaxError("A JSONObject text must begin with '{'");
    return (JSONObject)o; }
  public JSONArray nextJSONArray(){ Object o=nextValue();
    if(!(o instanceof JSONArray)) throw syntaxError("A JSONArray text must begin with '['");
    return (JSONArray)o; }
  public String next(int n){ if(pos+n>s.length()) throw syntaxError("Substring bounds error");
    String r=s.substring(pos,pos+n); pos+=n; return r; }
  public void skipTo(char c){ while(pos<s.length()&&s.charAt(pos)!=c) pos++; }
  public JSONException syntaxError(String m){ return new JSONException(m+" at "+pos); }
  public String toString(){ return " at "+pos+" of "+s; }
}
