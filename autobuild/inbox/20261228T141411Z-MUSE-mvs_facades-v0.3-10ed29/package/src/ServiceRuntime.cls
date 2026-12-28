/* One runtime service registry, JSON and XML envelopes identical.
   Architecture: Tom Dyer. Code: Muse.
   Canonical model is the JsonObject tree from JsonBoundary.cls. Both
   wire formats parse to it, dispatch once, render back in the format
   negotiated. Same operations, same errors, same correlation id. */

::class XmlCodec public
::method escape class; use arg s
  s=s~changeStr("&","&amp;"); s=s~changeStr("<","&lt;"); s=s~changeStr(">","&gt;")
  s=s~changeStr('"',"&quot;"); s=s~changeStr("'","&apos;")
  return s
::method unescape class; use arg s
  s=s~changeStr("&lt;","<"); s=s~changeStr("&gt;",">")
  s=s~changeStr("&quot;",'"'); s=s~changeStr("&apos;","'")
  s=s~changeStr("&amp;","&")
  return s
::method write class; use arg rootName,obj
  return '<?xml version="1.0" encoding="UTF-8"?>'||"0A"x||self~element(rootName,obj)
::method element class; use arg name,v
  select
    when v~isA(.JsonObject) then do
      attrs=""; body=""
      do k over v~keys
        if k~left(1)="@" then attrs=attrs||" "k~substr(2)'="'self~escape(v~get(k)~string)'"'
        else if k="#text" then body=body||self~escape(v~get(k)~string)
        else body=body||self~element(k,v~get(k))
      end
      if body="" then return "<"name||attrs"/>"
      return "<"name||attrs">"body"</"name">"
    end
    when v~isA(.JsonArray) then do
      out=""
      do item over v~items; out=out||self~element(name,item); end
      return out
    end
    when v~isA(.JsonNull) then return "<"name' nil="true"/>'
    when v~isA(.JsonBool) then return "<"name">"v~string"</"name">"
    otherwise return "<"name">"self~escape(v~string)"</"name">"
  end
::method parse class; use arg text
  p=.XmlParser~new(text); return p~document

::class XmlParser public
::attribute text; ::attribute pos; ::attribute len
::method init; expose text pos len; use arg text; pos=1; len=text~length
::method document; expose text pos len
  self~skipMisc
  root=self~element
  self~skipMisc
  if pos<=len then raise syntax 93.900 array("XMLB-001 trailing content at" pos)
  return root
::method skipMisc; expose text pos len
  do forever
    do while pos<=len & text~subchar(pos)~verify(" "||"09"x||"0A"x||"0D"x)=0; pos+=1; end
    if text~substr(pos,2)="<?" then do
      e=text~pos("?>",pos); if e=0 then raise syntax 93.900 array("XMLB-002 unterminated processing instruction")
      pos=e+2; iterate
    end
    if text~substr(pos,4)="<!--" then do
      e=text~pos("-->",pos); if e=0 then raise syntax 93.900 array("XMLB-003 unterminated comment")
      pos=e+3; iterate
    end
    return
  end
::method name; expose text pos len
  start=pos
  do while pos<=len & text~subchar(pos)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-:")=0; pos+=1; end
  if pos=start then raise syntax 93.900 array("XMLB-004 expected element name at" pos)
  return text~substr(start,pos-start)
::method element; expose text pos len
  if text~subchar(pos)\="<" then raise syntax 93.900 array("XMLB-005 expected < at" pos)
  pos+=1; tag=self~name; obj=.JsonObject~new; hasAttrs=.false
  do forever
    do while pos<=len & text~subchar(pos)=" "; pos+=1; end
    if text~substr(pos,2)="/>" then do; pos+=2; return self~finish(tag,obj,hasAttrs,""); end
    if text~subchar(pos)=">" then do; pos+=1; leave; end
    aname=self~name
    do while text~subchar(pos)=" "; pos+=1; end
    if text~subchar(pos)\="=" then raise syntax 93.900 array("XMLB-006 expected = after attribute" aname)
    pos+=1
    do while text~subchar(pos)=" "; pos+=1; end
    q=text~subchar(pos); pos+=1
    e=text~pos(q,pos); if e=0 then raise syntax 93.900 array("XMLB-007 unterminated attribute" aname)
    obj~put("@"aname,.XmlCodec~unescape(text~substr(pos,e-pos))); hasAttrs=.true; pos=e+1
  end
  body=""; hasChildren=.false
  do forever
    if pos>len then raise syntax 93.900 array("XMLB-008 unterminated element" tag)
    if text~substr(pos,2)="</" then do
      pos+=2; close=self~name
      if close\=tag then raise syntax 93.900 array("XMLB-009 closing" close "does not match" tag)
      if text~subchar(pos)\=">" then raise syntax 93.900 array("XMLB-010 expected > at" pos)
      pos+=1; return self~finish(tag,obj,hasAttrs,body,hasChildren)
    end
    if text~substr(pos,9)="<![CDATA[" then do
      e=text~pos("]]>",pos); if e=0 then raise syntax 93.900 array("XMLB-011 unterminated CDATA")
      body=body||text~substr(pos+9,e-pos-9); pos=e+3; iterate
    end
    if text~subchar(pos)="<" then do
      child=self~element; hasChildren=.true
      cname=child~keys[1]; cval=child~get(cname)
      if obj~has(cname) then do
        existing=obj~get(cname)
        if existing~isA(.JsonArray) then existing~append(cval)
        else do; a=.JsonArray~new; a~append(existing); a~append(cval); obj~put(cname,a); end
      end
      else obj~put(cname,cval)
      iterate
    end
    e=text~pos("<",pos); if e=0 then e=len+1
    body=body||.XmlCodec~unescape(text~substr(pos,e-pos)); pos=e
  end
::method finish; use arg tag,obj,hasAttrs,body,hasChildren
  if hasChildren==.nil then hasChildren=.false
  wrapper=.JsonObject~new
  if obj~get("@nil")="true" then do; wrapper~put(tag,.JsonNull~new); return wrapper; end
  text=body~strip
  if \hasAttrs & \hasChildren then wrapper~put(tag,self~typed(text))
  else do
    if text\="" then obj~put("#text",self~typed(text))
    wrapper~put(tag,obj)
  end
  return wrapper
::method typed; use arg text
  if text="true" then return .JsonBool~new(.true)
  if text="false" then return .JsonBool~new(.false)
  if text\="" & text~datatype("N") then return text
  return text

::class ServiceRegistry public
::attribute services; ::attribute counter
::method init; expose services counter; services=.directory~new; counter=0
::method register; expose services; use arg service,operation,handler,params
  key=service"/"operation
  if services[key]\==.nil then raise syntax 93.900 array("RT-001 duplicate registration" key)
  e=.directory~new; e["handler"]=handler; e["params"]=params
  services[key]=e; return self
::method operations; expose services
  a=.array~new; do k over services~allIndexes; a~append(k); end; return a~sort
::method dispatch; expose services counter; use arg envelope
  /* envelope: {correlationId,service,operation,params:{...}} canonical */
  corr=envelope~get("correlationId")
  if corr==.nil then do; counter+=1; corr="corr-"counter; end
  service=envelope~get("service"); operation=envelope~get("operation")
  resp=.JsonObject~new
  resp~put("correlationId",corr); resp~put("service",service); resp~put("operation",operation)
  entry=services[service"/"operation]
  if entry==.nil then return self~error(resp,"RT-002","unknown operation" service"/"operation)
  params=envelope~get("params")
  if params==.nil then params=.JsonObject~new
  spec=entry["params"]
  if spec\==.nil then do p over spec~items
    if p~get("required")~isA(.JsonBool) & p~get("required")~value & \params~has(p~get("name")) then
      return self~error(resp,"RT-003","missing required param" p~get("name") "for" service"/"operation)
  end
  signal on syntax name failed
  res=entry["handler"]~call(params,self)
  resp~put("status","OK"); resp~put("result",res); return resp
  failed:
    msg=condition("O")~message
    parse var msg code rest
    if code~left(3)\="RT-" & code~left(5)\="JSONB" & code~left(4)\="XMLB" then code="RT-099"
    return self~error(resp,code,msg)
::method error; use arg resp,code,msg
  resp~put("status","ERROR")
  e=.JsonObject~new; e~put("code",code); e~put("message",msg)
  resp~put("error",e); return resp
::method handle; use arg payload,contentType,accept
  /* Content negotiation. Returns directory: body, contentType. */
  if contentType==.nil | contentType="auto" then do
    t=payload~strip
    if t~left(1)="<" then contentType="application/xml"
    else if t~left(1)="{" then contentType="application/json"
    else raise syntax 93.900 array("RT-004 cannot detect envelope format - say application/json or application/xml")
  end
  if accept==.nil | accept="*/*" then accept=contentType
  parse var accept acceptType ";" .
  acceptType=acceptType~strip
  if acceptType\="application/json" & acceptType\="application/xml" & acceptType\="text/xml" then
    raise syntax 93.900 array("RT-005 unsupported Accept" accept "- application/json or application/xml")
  signal on syntax name badEnvelope
  if contentType="application/json" then envelope=.JsonParser~parse(payload)
  else if contentType="application/xml" | contentType="text/xml" then do
    doc=.XmlCodec~parse(payload); envelope=doc~get(doc~keys[1])
    if \envelope~isA(.JsonObject) then raise syntax 93.900 array("RT-006 XML envelope root must hold service/operation")
  end
  else raise syntax 93.900 array("RT-007 unsupported Content-Type" contentType)
  resp=self~dispatch(envelope)
  out=.directory~new; out["contentType"]=acceptType
  if acceptType="application/json" then out["body"]=.JsonWriter~write(resp)
  else out["body"]=.XmlCodec~write("response",resp)
  return out
  badEnvelope: raise syntax 93.900 array(condition("O")~message)
::method describeJson; expose services
  o=.JsonObject~new; ops=.JsonArray~new
  do k over self~operations
    parse var k service "/" operation
    e=.JsonObject~new; e~put("service",service); e~put("operation",operation)
    if services[k]["params"]\==.nil then e~put("params",services[k]["params"])
    ops~append(e)
  end
  o~put("operations",ops); return .JsonWriter~write(o)
::method describeXsd; expose services
  lines=.array~new
  lines~append('<?xml version="1.0" encoding="UTF-8"?>')
  lines~append('<xs:schema xmlns:xs="http://www.w3.org/2001/XMLSchema">')
  lines~append('  <xs:element name="envelope"><xs:complexType><xs:sequence>')
  lines~append('    <xs:element name="correlationId" type="xs:string" minOccurs="0"/>')
  lines~append('    <xs:element name="service" type="xs:string"/>')
  lines~append('    <xs:element name="operation" type="xs:string"/>')
  lines~append('    <xs:element name="params"><xs:complexType><xs:sequence>')
  seen=.directory~new
  do k over self~operations
    spec=services[k]["params"]; if spec==.nil then iterate
    do p over spec~items
      if seen[p~get("name")]\==.nil then iterate
      seen[p~get("name")]=1
      type=p~get("type"); if type==.nil then type="string"
      xs="xs:string"; if type="integer" then xs="xs:integer"; if type="number" then xs="xs:decimal"; if type="boolean" then xs="xs:boolean"
      lines~append('      <xs:element name="'p~get("name")'" type="'xs'" minOccurs="0"/>')
    end
  end
  lines~append('    </xs:sequence></xs:complexType></xs:element>')
  lines~append('  </xs:sequence></xs:complexType></xs:element>')
  lines~append('</xs:schema>')
  return lines~makestring("L","0A"x)

/* Behavioural service stubs. Plug own work by registering own handler:
   handler is any object answering call(params,registry)->JsonObject. */
::class MvsServices public
::attribute queues; ::attribute tables; ::attribute files; ::attribute jobs; ::attribute jobSeq
::method init; expose queues tables files jobs jobSeq
  queues=.directory~new; tables=.directory~new; files=.directory~new; jobs=.directory~new; jobSeq=0
::method registerAll; use arg registry
  registry~register("mq","put",.ServiceHandler~new(self,"mqPut"),self~spec("queue:string:1,message:string:1"))
  registry~register("mq","get",.ServiceHandler~new(self,"mqGet"),self~spec("queue:string:1"))
  registry~register("mq","depth",.ServiceHandler~new(self,"mqDepth"),self~spec("queue:string:1"))
  registry~register("db2","exec",.ServiceHandler~new(self,"db2Exec"),self~spec("sql:string:1"))
  registry~register("cics","link",.ServiceHandler~new(self,"cicsLink"),self~spec("program:string:1,commarea:string:0"))
  registry~register("kicks","link",.ServiceHandler~new(self,"cicsLink"),self~spec("program:string:1,commarea:string:0"))
  registry~register("file","write",.ServiceHandler~new(self,"fileWrite"),self~spec("name:string:1,record:string:1"))
  registry~register("file","read",.ServiceHandler~new(self,"fileRead"),self~spec("name:string:1"))
  registry~register("job","submit",.ServiceHandler~new(self,"jobSubmit"),self~spec("jcl:string:1"))
  registry~register("job","status",.ServiceHandler~new(self,"jobStatus"),self~spec("jobId:string:1"))
  return registry
::method spec; use arg text
  a=.JsonArray~new
  do item over text~makearray(",")
    parse var item name ":" type ":" req
    o=.JsonObject~new; o~put("name",name); o~put("type",type); o~put("required",.JsonBool~new(req="1"))
    a~append(o)
  end
  return a
::method result; use arg pairs
  o=.JsonObject~new
  do i=1 to pairs~items by 2; o~put(pairs[i],pairs[i+1]); end
  return o
::method mqPut; expose queues; use arg p
  q=p~get("queue"); if queues[q]==.nil then queues[q]=.array~new
  queues[q]~append(p~get("message"))
  return self~result(.array~of("queue",q,"depth",queues[q]~items))
::method mqGet; expose queues; use arg p
  q=p~get("queue")
  if queues[q]==.nil then raise syntax 93.900 array("RT-2033 MQGET empty queue" q "reason 2033")
  if queues[q]~items=0 then raise syntax 93.900 array("RT-2033 MQGET empty queue" q "reason 2033")
  msg=queues[q][1]; queues[q]~delete(1)
  return self~result(.array~of("queue",q,"message",msg,"depth",queues[q]~items))
::method mqDepth; expose queues; use arg p
  q=p~get("queue"); d=0; if queues[q]\==.nil then d=queues[q]~items
  return self~result(.array~of("queue",q,"depth",d))
::method db2Exec; expose tables; use arg p
  sql=p~get("sql")~strip
  parse upper var sql verb rest
  select
    when verb="INSERT" then do
      parse var rest "INTO" table "VALUES" values
      table=table~strip; values=values~strip~strip("L","(")~strip("T",")")
      if tables[table]==.nil then tables[table]=.array~new
      tables[table]~append(values)
      return self~result(.array~of("sqlcode",0,"rowsAffected",1,"table",table))
    end
    when verb="SELECT" then do
      parse var rest "*" "FROM" table
      table=table~strip
      if tables[table]==.nil then raise syntax 93.900 array("RT-0204 DB2 unknown table" table "SQLCODE -204")
      rows=.JsonArray~new; do r over tables[table]; rows~append(r); end
      return self~result(.array~of("sqlcode",0,"table",table,"rows",rows))
    end
    otherwise raise syntax 93.900 array("RT-0104 DB2 unsupported statement" verb "SQLCODE -104 - stub subset INSERT/SELECT")
  end
::method cicsLink; use arg p
  comm=p~get("commarea"); if comm==.nil then comm=""
  return self~result(.array~of("program",p~get("program"),"resp",0,"commarea",comm~upper))
::method fileWrite; expose files; use arg p
  name=p~get("name"); if files[name]==.nil then files[name]=.array~new
  files[name]~append(p~get("record"))
  return self~result(.array~of("name",name,"records",files[name]~items))
::method fileRead; expose files; use arg p
  name=p~get("name")
  if files[name]==.nil then raise syntax 93.900 array("RT-0013 file not found" name "RESP 13 FILENOTFOUND")
  recs=.JsonArray~new; do r over files[name]; recs~append(r); end
  return self~result(.array~of("name",name,"records",recs))
::method jobSubmit; expose jobs jobSeq; use arg p
  jobSeq+=1; id="JOB"right(jobSeq,5,"0")
  jcl=p~get("jcl"); parse var jcl firstLine "0A"x .
  jobs[id]="ENDED RC=0000"
  return self~result(.array~of("jobId",id,"status",jobs[id]))
::method jobStatus; expose jobs; use arg p
  id=p~get("jobId")
  if jobs[id]==.nil then raise syntax 93.900 array("RT-0004 unknown job" id)
  return self~result(.array~of("jobId",id,"status",jobs[id]))

::class ServiceHandler public
::attribute target; ::attribute methodName
::method init; expose target methodName; use arg target,methodName
::method call; expose target methodName; use arg params,registry
  return target~send(methodName,params)
::requires "JsonBoundary.cls"
