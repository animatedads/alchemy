import org.json.*;
import java.util.Iterator;
/* dev52 fuller org.json proof. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
public class Json52 {
  static StringBuilder b;
  static void a(Object o){ b.append(o).append(';'); }
  public static String check(String input){
    b=new StringBuilder();
    JSONObject j=new JSONObject("{\"name\":\""+input+"\",\"n\":42,\"f\":2.5,\"ok\":true,"
      +"\"nil\":null,\"arr\":[1,\"two\",false,null,{\"x\":7}],\"obj\":{\"k\":\"v\"}}");
    a(j.length()); a(j.getString("name")); a(j.getInt("n")); a(j.getLong("n"));
    a(j.getDouble("f")); a(j.getBoolean("ok")); a(j.isNull("nil")); a(j.isNull("missing"));
    a(j.optString("missing","dflt")); a(j.optInt("n")); a(j.optInt("name",-1));
    a(j.optLong("missing",9L)); a(j.optDouble("f")); a(j.optBoolean("ok"));
    a(j.optJSONArray("arr").length()); a(j.optJSONObject("obj").getString("k"));
    a(j.optJSONArray("obj")==null); a(j.opt("missing")==null);
    JSONArray arr=j.getJSONArray("arr");
    a(arr.length()); a(arr.getInt(0)); a(arr.getString(1)); a(arr.getBoolean(2));
    a(arr.isNull(3)); a(arr.getJSONObject(4).getInt("x")); a(arr.optString(99,"none"));
    a(arr.optInt(0)); a(arr.optDouble(0)); a(arr.join("|"));
    JSONObject p=new JSONObject();
    p.put("s","x").put("i",3).put("l",4000000000L).put("d",1.25).put("b",false)
     .put("arr",new JSONArray("[9,8]")).put("obj",new JSONObject("{\"a\":1}"))
     .put("nil",(Object)null);
    a(p.toString());
    p.accumulate("acc","one"); p.accumulate("acc","two"); a(p.getJSONArray("acc").toString());
    p.append("acc","three"); a(p.getJSONArray("acc").length());
    p.increment("cnt"); p.increment("cnt"); a(p.getInt("cnt"));
    a(p.remove("s")); a(p.has("s")); a(p.remove("s")==null);
    Iterator<String> it=p.keys(); StringBuilder ks=new StringBuilder();
    while(it.hasNext()){ if(ks.length()>0)ks.append(','); ks.append(it.next()); }
    a(ks.toString()); a(p.names().length());
    JSONArray q=new JSONArray(); q.put("a").put(2).put(true).put(2.5).put((Object)null);
    a(q.toString()); q.put(7,"z"); a(q.length()); a(q.isNull(5)); a(q.getString(7));
    a(q.remove(0)); a(q.length()); a(q.toString());
    a(new JSONObject("{\"a\":[1,{\"b\":2}]}").toString(2));
    a(new JSONArray("[1,[2,3]]").toString(1));
    a(JSONObject.quote("a\"b\n\u03b1"));
    JSONTokener t=new JSONTokener("  {\"t\":[3,4]} tail");
    JSONObject tj=new JSONObject(t); a(tj.getJSONArray("t").getInt(1));
    JSONTokener t2=new JSONTokener("'hi' rest");
    a(t2.nextClean()); a(t2.nextString('\''));
    try{ j.getString("n"); a("no-throw"); }catch(JSONException e){ a("threw"); }
    try{ p.put("bad",Double.NaN); a("no-throw"); }catch(JSONException e){ a("threw"); }
    a(new JSONArray("[true]").optBoolean(0));
    a(new JSONObject("{}").names()==null);
    return b.toString();
  }
  public static void main(String[] args){ System.out.println(check(args.length>0?args[0]:"marc")); }
}
