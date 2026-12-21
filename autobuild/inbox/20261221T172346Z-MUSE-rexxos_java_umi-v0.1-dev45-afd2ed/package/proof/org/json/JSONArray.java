package org.json;
/* Minimal org.json subset, guest-friendly (arrays only, no collections):
   canonical compact ensure_ascii toString. Kind tags parallel values:
   0 null 1 string 2 long 3 double 4 bool 5 array 6 object. */
public class JSONArray {
  Object[] v=new Object[8]; int[] kind=new int[8]; int n=0;
  public JSONArray(){}
  void addRaw(Object o,int k){ if(n==v.length){ Object[] nv=new Object[n*2]; int[] nk=new int[n*2];
      for(int i=0;i<n;i++){nv[i]=v[i];nk[i]=kind[i];} v=nv; kind=nk; }
    v[n]=o; kind[n]=k; n++; }
  public int length(){return n;}
  public Object get(int i){ if(i<0||i>=n) throw new JSONException("JSONArray["+i+"] not found."); return v[i]; }
  int kindAt(int i){return kind[i];}
  public JSONArray put(Object o){ if(o==null){addRaw(JSONObject.NULL,0);}
    else if(o instanceof JSONArray){addRaw(o,5);}
    else if(o instanceof JSONObject){addRaw(o,6);}
    else {addRaw(o,1);} return this; }
  public String toString(){ StringBuilder b=new StringBuilder("[");
    for(int i=0;i<n;i++){ if(i>0)b.append(','); b.append(JSONObject.write(v[i],kind[i])); }
    return b.append(']').toString(); }
}
