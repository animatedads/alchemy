import org.json.*;
import java.util.*;
/* dev62 org.json Map/Collection/wrap/toMap proof. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
public class Json62 {
  enum Colour { RED, GREEN }
  static StringBuilder b;
  static void a(Object o){ b.append(o).append(';'); }
  public static String check(String input){
    b=new StringBuilder();
    HashMap<String,Object> inner=new HashMap<String,Object>();
    inner.put("x",7); inner.put("s",input);
    ArrayList<Object> list=new ArrayList<Object>();
    list.add(1); list.add("two"); list.add(inner); list.add(null); list.add(true);
    HashMap<String,Object> m=new HashMap<String,Object>();
    m.put("list",list); m.put("n",42); m.put("f",2.5); m.put("nil",null);
    JSONObject j=new JSONObject(m);
    a(j.length()); a(j.getInt("n")); a(j.getDouble("f")); a(j.isNull("nil"));
    JSONArray la=j.getJSONArray("list");
    a(la.length()); a(la.getInt(0)); a(la.getString(1));
    a(la.getJSONObject(2).getInt("x")); a(la.getJSONObject(2).getString("s"));
    a(la.isNull(3)); a(la.getBoolean(4));
    a(new JSONArray(list).length());
    a(new JSONArray(new String[]{"a","b"}).toString());
    a(new JSONArray(new int[]{3,4,5}).toString());
    a(new JSONArray(new long[]{4000000000L}).getLong(0));
    a(new JSONArray(new boolean[]{true,false}).toString());
    a(new JSONArray((Object)new double[]{1.5,2.5}).toString());
    a(JSONObject.wrap(m) instanceof JSONObject);
    a(JSONObject.wrap(list) instanceof JSONArray);
    a(JSONObject.wrap("s")); a(JSONObject.wrap(9));
    a(JSONObject.wrap(null)==null);
    a(JSONObject.wrap(Double.NaN)==null);
    a(JSONObject.wrap(Colour.RED));
    a(JSONObject.wrap(Character.valueOf('q')));
    JSONObject p=new JSONObject(); p.put("m",inner); p.put("l",list);
    a(p.getJSONObject("m").getInt("x")); a(p.getJSONArray("l").length());
    Map<String,Object> tm=j.toMap();
    a(tm.size()); a(tm.get("n")); a(tm.get("nil")==null);
    List<Object> tl=(List<Object>)tm.get("list");
    a(tl.size()); a(tl.get(1));
    Map<String,Object> ti=(Map<String,Object>)tl.get(2);
    a(ti.get("x")); a(ti.get("s"));
    List<Object> direct=new JSONArray("[1,\"a\",{\"k\":[2]}]").toList();
    a(direct.size()); a(direct.get(1));
    a(((List<Object>)((Map<String,Object>)direct.get(2)).get("k")).get(0));
    a(new JSONObject((Map<String,Object>)null).length());
    a(new JSONArray((Collection<Object>)null).length());
    try{ new JSONArray((Object)"nope"); a("no-throw"); }
    catch(JSONException e){ a("threw"); }
    return b.toString();
  }
  public static void main(String[] args){ System.out.println(check(args.length>0?args[0]:"marc")); }
}
