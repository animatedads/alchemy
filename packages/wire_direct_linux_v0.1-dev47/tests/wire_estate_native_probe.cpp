/* Real ABI-4 C TestRenderer to ooRexx callback adapter. Event data is copied
 * during the callback; no C pointer or native ordinal reaches the event. */
#include "wire_rexx_event_bridge.hpp"
#include <cstdio>
#include <string>
#include <vector>
extern "C" {
#include "wire_test_renderer.h"
#ifdef WIRE_NATIVE_GTK4
WireRenderer *wire_gtk4_renderer_new(void);
#endif
}
#ifdef WIRE_NATIVE_GTK4
#include "wire_gtk_test_widgets.h"
#endif
struct Rows {
    std::vector<std::string> ids;
    uint64_t base;
};
static uint64_t total(void *) { return 200000; }
static size_t pull(void *ctx,uint64_t start,size_t n,WireListRow *out) {
    auto &rows=*static_cast<Rows*>(ctx);
    if (n!=rows.ids.size()) return 0;
    if(start!=rows.base) {
        for(size_t i=0;i<n;i++) rows.ids[i]="row:"+std::to_string(start+i+1);
        rows.base=start;
    }
    for(size_t i=0;i<n;i++) out[i]={start+i+1,rows.ids[i].c_str(),"","synthetic",""};
    return n;
}
struct Capture {
    RexxCallContext *context;
    RexxObjectPtr port;
    RexxObjectPtr event;
    size_t count;
    size_t calls;
};
static void on_event(void *ctx,const WireNativeEvent *e) {
    auto &c=*static_cast<Capture*>(ctx);
    ++c.calls;
    c.event=wire_capture_rexx_event(c.context->threadContext,c.port,e,c.count);
}
RexxRoutine7(RexxObjectPtr,wire_estate_native_event,RexxObjectPtr,port,CSTRING,source,CSTRING,trigger,uint64_t,start,size_t,count,size_t,ordinal,CSTRING,stable) {
    if (!count || count>512 || ordinal>=count) return context->Nil();
#ifdef WIRE_NATIVE_GTK4
    auto *r=wire_gtk4_renderer_new();
#else
    auto *r=wire_test_renderer_new();
#endif
    if(!r) return context->Nil();
    Capture capture{context,port,context->Nil(),count,0};
    Rows rows; rows.base=start;
    rows.ids.reserve(count);
    for(size_t i=0;i<count;i++) rows.ids.push_back("row:"+std::to_string(start+i+1));
    rows.ids[ordinal]=stable;
    WireListSource list{&rows,total,pull};
    WireProperty id{"id",source};
#ifdef WIRE_NATIVE_GTK4
    const bool range=std::string(trigger)=="RangeRequested";
    const bool selection=std::string(trigger)=="SelectionChanged";
    const bool collection=range||selection;
    // The process may contain other GtkWindows (including deferred teardown
    // from earlier probes). Identify this probe's window, not the global count.
    static unsigned long serial=0;
    const std::string title="Wire estate probe "+std::to_string(++serial);
    WireProperty title_prop{"title",title.c_str()};
    WireResult rc=r->v->create(r,10,WIRE_WINDOW,0);
    if(rc==WIRE_OK) rc=r->v->set_property(r,10,&title_prop);
    if(rc==WIRE_OK&&collection) rc=r->v->create(r,11,WIRE_SCROLL,10);
    if(rc==WIRE_OK) rc=r->v->create(r,1,collection?WIRE_VIRTUAL_LIST:WIRE_BUTTON,collection?11:10);
    if(rc==WIRE_OK) rc=r->v->set_property(r,1,&id);
    if(rc==WIRE_OK) rc=r->v->set_dispatch(r,on_event,&capture);
    if(rc==WIRE_OK&&collection) rc=r->v->bind_list(r,1,&list);
    if(rc==WIRE_OK&&collection) {
        // The first displayed range must differ from the requested range.
        if(range&&start==0) rc=WIRE_EINVAL;
        else rc=r->v->show_list_range(r,1,range?0:start,count);
    }
    GtkWindow *window=nullptr;
    GListModel *windows=gtk_window_get_toplevels();
    if(rc==WIRE_OK) {
        for(guint i=0;i<g_list_model_get_n_items(windows);++i) {
            auto *candidate=GTK_WINDOW(g_list_model_get_item(windows,i));
            const char *actual=gtk_window_get_title(candidate);
            if(actual&&title==actual) { window=candidate; break; }
            g_object_unref(candidate);
        }
    }
    if(rc==WIRE_OK&&!window) rc=WIRE_ESTATE;
    if(rc==WIRE_OK) {
        if(range) {
            auto *bar=wire_find_backing_bar(GTK_WIDGET(window),200000.0);
            if(!bar) rc=WIRE_ESTATE;
            else {
                auto *adjustment=gtk_scrollbar_get_adjustment(bar);
                const double before=gtk_adjustment_get_value(adjustment);
                gtk_adjustment_set_value(adjustment,static_cast<double>(start));
                const double after=gtk_adjustment_get_value(adjustment);
                if(after!=static_cast<double>(start)||capture.calls!=1||capture.event==context->Nil()) {
                    std::fprintf(stderr,"GTK range probe: before=%.0f after=%.0f requested=%llu calls=%zu page=%.0f upper=%.0f event=%s\n",
                        before,after,static_cast<unsigned long long>(start),capture.calls,
                        gtk_adjustment_get_page_size(adjustment),gtk_adjustment_get_upper(adjustment),
                        capture.event&&capture.event!=context->Nil()?"captured":"missing");
                    rc=WIRE_ESTATE;
                }
            }
        } else if(selection) {
            auto *widget=wire_find_widget(GTK_WIDGET(window),GTK_TYPE_LIST_BOX);
            auto *row=widget?gtk_list_box_get_row_at_index(GTK_LIST_BOX(widget),static_cast<int>(ordinal)):nullptr;
            if(!row) rc=WIRE_ESTATE;
            else g_signal_emit_by_name(widget,"row-activated",row);
        } else {
            auto *button=wire_find_widget(GTK_WIDGET(window),GTK_TYPE_BUTTON);
            if(!button||std::string(trigger)!="Click") rc=WIRE_EINVAL;
            else g_signal_emit_by_name(button,"clicked");
        }
    }
    if(rc!=WIRE_OK||capture.calls!=1||!capture.event||capture.event==context->Nil()) {
        std::fprintf(stderr,"GTK estate probe: source=%s trigger=%s rc=%d windows=%u matched=%d callbacks=%zu\n",
            source,trigger,static_cast<int>(rc),g_list_model_get_n_items(windows),window!=nullptr,capture.calls);
        if(rc==WIRE_OK) rc=WIRE_ESTATE;
    }
    if(window) g_object_unref(window);
#else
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
#endif
    r->v->destroy(r);
    return rc==WIRE_OK && capture.event ? capture.event:context->Nil();
}
RexxRoutine0(CSTRING,wire_estate_backend) {
    (void)context;
#ifdef WIRE_NATIVE_GTK4
    return "gtk4";
#else
    return "headless";
#endif
}
static RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(wire_estate_native_event,wire_estate_native_event),REXX_TYPED_ROUTINE(wire_estate_backend,wire_estate_backend),REXX_LAST_ROUTINE()};
RexxPackageEntry wire_estate_native_probe_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"wire_estate_native_probe","0.1-dev47",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(wire_estate_native_probe);
