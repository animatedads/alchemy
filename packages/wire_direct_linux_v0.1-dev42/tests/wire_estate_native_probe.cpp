/* Real ABI-4 C TestRenderer to ooRexx callback adapter. Event data is copied
 * during the callback; no C pointer or native ordinal reaches the event. */
#include "wire_rexx_event_bridge.hpp"
#include <string>
#include <vector>
extern "C" {
#include "wire_test_renderer.h"
}
struct Rows {
    std::vector<std::string> ids;
    uint64_t base;
};
static uint64_t total(void *) { return 200000; }
static size_t pull(void *ctx,uint64_t start,size_t n,WireListRow *out) {
    auto &rows=*static_cast<Rows*>(ctx);
    if (start!=rows.base || n!=rows.ids.size()) return 0;
    for(size_t i=0;i<n;i++) out[i]={start+i+1,rows.ids[i].c_str(),"","synthetic",""};
    return n;
}
struct Capture {
    RexxCallContext *context;
    RexxObjectPtr port;
    RexxObjectPtr event;
    size_t count;
};
static void on_event(void *ctx,const WireNativeEvent *e) {
    auto &c=*static_cast<Capture*>(ctx);
    c.event=wire_capture_rexx_event(c.context->threadContext,c.port,e,c.count);
}
RexxRoutine7(RexxObjectPtr,wire_estate_native_event,RexxObjectPtr,port,CSTRING,source,CSTRING,trigger,uint64_t,start,size_t,count,size_t,ordinal,CSTRING,stable) {
    if (!count || count>512 || ordinal>=count) return context->Nil();
    auto *r=wire_test_renderer_new();
    if(!r) return context->Nil();
    Capture capture{context,port,context->Nil(),count};
    Rows rows; rows.base=start;
    rows.ids.reserve(count);
    for(size_t i=0;i<count;i++) rows.ids.push_back("row:"+std::to_string(start+i+1));
    rows.ids[ordinal]=stable;
    WireListSource list{&rows,total,pull};
    WireProperty id{"id",source};
    WireResult rc=r->v->create(r,1,WIRE_VIRTUAL_LIST,0);
    if(rc==WIRE_OK) rc=r->v->set_property(r,1,&id);
    if(rc==WIRE_OK) rc=r->v->set_dispatch(r,on_event,&capture);
    if(rc==WIRE_OK) rc=r->v->bind_list(r,1,&list);
    if(rc==WIRE_OK) {
        if(std::string(trigger)=="RangeRequested") rc=wire_test_renderer_request_range(r,1,start,count);
        else if(std::string(trigger)=="SelectionChanged") {
            rc=r->v->show_list_range(r,1,start,count);
            if(rc==WIRE_OK) rc=wire_test_renderer_select_visible(r,1,ordinal);
        } else rc=wire_test_renderer_fire(r,source,trigger);
    }
    r->v->destroy(r);
    return rc==WIRE_OK && capture.event ? capture.event:context->Nil();
}
static RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(wire_estate_native_event,wire_estate_native_event),REXX_LAST_ROUTINE()};
RexxPackageEntry wire_estate_native_probe_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"wire_estate_native_probe","0.1-dev42",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(wire_estate_native_probe);
