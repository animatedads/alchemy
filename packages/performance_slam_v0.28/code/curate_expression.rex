/* Private engine-only event projection; no source words or names. */
parse arg source dest
x=.json~fromJsonFile(source); y=.directory~new
do k over .array~of("profile","schema","channelNames","baseline","gainReference","p10","p50","p90","p99","blinksPerMinute")
 if x~hasIndex(k) then y[k]=x[k]
end
events=.array~new
do e over x["events"]
 r=.directory~new
 do k over .array~of("video","shot","channel","onsetMs","apexMs","offsetMs","durationMs","speaking","listening","apexDelta","coactivation")
   r[k]=e[k]
 end
 events~append(r)
end
y["events"]=events
.json~toJsonFile(dest,y)
exit 0
::requires "json.cls"
