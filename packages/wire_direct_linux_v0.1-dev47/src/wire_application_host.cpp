/* Generic synchronous ooRexx application host. Native handles stay here.
 * Source and projection authority remain with the application's Rexx objects. */
#include "wire_rexx_event_bridge.hpp"
#include <array>
#include <map>
#include <string>
#include <vector>
#include <cstdio>
extern "C" {
#include "wire_ui_loader.h"
#include "wire_test_renderer.h"
#ifdef WIRE_NATIVE_GTK4
WireRenderer *wire_gtk4_renderer_new(void);
#endif
}
struct Source {
    RexxThreadContext *rx;
    RexxObjectPtr object;
    std::vector<std::array<std::string,4>> strings;
    bool failed=false;
};
static uint64_t count_rows(void *ctx) {
    auto &s=*static_cast<Source*>(ctx);
    if(s.failed||s.rx->CheckCondition()) return 0;
    auto value=s.rx->SendMessage0(s.object,"COUNT");
    uint64_t n=0;
    if(!value||!s.rx->ObjectToUnsignedInt64(value,&n)||s.rx->CheckCondition()){fprintf(stderr,"count invalid\n");s.failed=true;}
    if(value) s.rx->ReleaseLocalReference(value);
    return s.failed?0:n;
}
static size_t range_rows(void *ctx,uint64_t start,size_t count,WireListRow *out) {
    auto &s=*static_cast<Source*>(ctx); auto *rx=s.rx;
    if(s.failed||rx->CheckCondition()||count>512) return 0;
    auto first=rx->UnsignedInt64ToObject(start), size=rx->UnsignedInt64ToObject(count);
    auto result=rx->SendMessage2(s.object,"RANGE",first,size);
    rx->ReleaseLocalReference(first);rx->ReleaseLocalReference(size);
    if(!result||rx->CheckCondition()||!rx->IsArray(result)) {fprintf(stderr,"range result invalid\n");s.failed=true;return 0;}
    auto rows=static_cast<RexxArrayObject>(result); size_t n=rx->ArrayItems(rows);
    if(n>count){s.failed=true;rx->ReleaseLocalReference(result);return 0;}
    s.strings.resize(n);
    const char *fields[]={"STABLEID","FROM","SUBJECT","DATE"};
    for(size_t i=0;i<n;i++) {
        auto row=rx->ArrayAt(rows,i+1);
        if(!row||!rx->IsDirectory(row)){s.failed=true;break;}
        auto d=static_cast<RexxDirectoryObject>(row);
        auto identity=rx->DirectoryAt(d,"IDENTITY");uint64_t id=0;
        if(!identity||!rx->ObjectToUnsignedInt64(identity,&id)){fprintf(stderr,"identity invalid\n");s.failed=true;rx->ReleaseLocalReference(row);break;}
        rx->ReleaseLocalReference(identity);
        for(size_t j=0;j<4;j++) {
            auto value=rx->DirectoryAt(d,fields[j]);
            if(!value||!rx->IsString(value)){fprintf(stderr,"field invalid %s\n",fields[j]);s.failed=true;break;}
            s.strings[i][j]=rx->CString(value);rx->ReleaseLocalReference(value);
        }
        rx->ReleaseLocalReference(row);
        if(s.failed||s.strings[i][0].empty()){s.failed=true;break;}
        auto &v=s.strings[i];out[i]={id,v[0].c_str(),v[1].c_str(),v[2].c_str(),v[3].c_str()};
    }
    rx->ReleaseLocalReference(result);
    return s.failed||rx->CheckCondition()?0:n;
}
struct Host {
    RexxThreadContext *rx;
    RexxObjectPtr port,projection;
    WireRenderer *renderer;
    std::map<std::string,WireHandle> handles;
    std::map<std::string,size_t> windows;
    bool failed=false;
};
static void loaded(void *ctx,const char *id,WireHandle h,WireElementKind) {
    auto &a=*static_cast<Host*>(ctx);if(id&&*id)a.handles.emplace(id,h);
}
static void list_loaded(void *ctx,const char *id,WireHandle,const char*,uint64_t,size_t count) {
    auto &a=*static_cast<Host*>(ctx);if(id&&*id)a.windows.emplace(id,count);
}
static void apply(Host &a) {
    auto *rx=a.rx;
    auto result=rx->SendMessage0(a.projection,"TAKEEFFECTS");
    if(!result||rx->CheckCondition()||!rx->IsArray(result)){a.failed=true;return;}
    auto effects=static_cast<RexxArrayObject>(result);
    for(size_t i=1;i<=rx->ArrayItems(effects)&&!a.failed;i++) {
        auto e=rx->ArrayAt(effects,i);
        if(!e||!rx->IsArray(e)){a.failed=true;break;}
        auto row=static_cast<RexxArrayObject>(e);
        if(rx->ArrayItems(row)!=4){a.failed=true;rx->ReleaseLocalReference(e);break;}
        auto op=rx->ArrayAt(row,1),id=rx->ArrayAt(row,2),key=rx->ArrayAt(row,3),val=rx->ArrayAt(row,4);
        WireResult rc=WIRE_EINVAL;
        if(op&&id&&key&&val&&rx->IsString(op)&&rx->IsString(id)) {
            std::string operation=rx->CString(op), name=rx->CString(id);
            auto h=a.handles.find(name);
            if(h!=a.handles.end()&&operation=="property"&&rx->IsString(key)&&rx->IsString(val)) {
                WireProperty p={rx->CString(key),rx->CString(val)};rc=a.renderer->v->set_property(a.renderer,h->second,&p);
            } else if(h!=a.handles.end()&&operation=="range") {
                uint64_t start=0,n=0;auto w=a.windows.find(name);
                if(w!=a.windows.end()&&rx->ObjectToUnsignedInt64(key,&start)&&rx->ObjectToUnsignedInt64(val,&n)&&n&&n<=w->second)
                    rc=a.renderer->v->show_list_range(a.renderer,h->second,start,static_cast<size_t>(n));
            }
        }
        for(auto x:{op,id,key,val,e})if(x)rx->ReleaseLocalReference(x);
        if(rc!=WIRE_OK||rx->CheckCondition())a.failed=true;
    }
    rx->ReleaseLocalReference(result);
}
static void event(void *ctx,const WireNativeEvent *e) {
    auto &a=*static_cast<Host*>(ctx);auto *rx=a.rx;
    if(a.failed||rx->CheckCondition()||!e||!e->source_id)return;
    auto w=a.windows.find(e->source_id);
    auto captured=wire_capture_rexx_event(rx,a.port,e,w==a.windows.end()?0:w->second);
    if(!captured||rx->CheckCondition()){a.failed=true;return;}
    if(captured!=rx->Nil()) {
        auto delivered=rx->SendMessage1(a.port,"DELIVER",captured);
        if(delivered)rx->ReleaseLocalReference(delivered);
        if(rx->CheckCondition())a.failed=true;else apply(a);
        rx->ReleaseLocalReference(captured);
    }
}
RexxRoutine3(int,wire_host_run,CSTRING,path,RexxObjectPtr,app,CSTRING,mode) {
    auto *rx=context->threadContext;
    const std::string backend(mode);
#ifdef WIRE_NATIVE_GTK4
    if(backend!="gtk4")return 2;
    auto *r=wire_gtk4_renderer_new();
#else
    if(backend!="headless-test")return 2;
    auto *r=wire_test_renderer_new();
#endif
    if(!r)return 3;
    auto port=rx->SendMessage0(app,"PORT"),projection=rx->SendMessage0(app,"PROJECTION"),objects=rx->SendMessage0(app,"SOURCES");
    if(!port||!projection||!objects||rx->CheckCondition()||!rx->IsDirectory(objects)){r->v->destroy(r);return 4;}
    Host a{rx,port,projection,r,{},{},false};
    // Each declarative source name is mapped to a Rexx source object; no native data authority.
    auto indexes=rx->SendMessage0(objects,"ALLINDEXES");
    if(!indexes||!rx->IsArray(indexes)||rx->CheckCondition()){r->v->destroy(r);return 4;}
    auto names=static_cast<RexxArrayObject>(indexes);size_t n=rx->ArrayItems(names);
    std::vector<std::string> keys;std::vector<Source> sources;std::vector<WireListSource> lists;std::vector<WireNamedListSource> named;
    keys.reserve(n);sources.reserve(n);lists.reserve(n);named.reserve(n);
    for(size_t i=1;i<=n;i++) {
        auto key=rx->ArrayAt(names,i);if(!key||!rx->IsString(key)){a.failed=true;break;}
        std::string name=rx->CString(key);auto object=rx->DirectoryAt(static_cast<RexxDirectoryObject>(objects),name.c_str());
        if(!object){a.failed=true;break;}
        keys.push_back(name);sources.push_back({rx,object,{},false});lists.push_back({&sources.back(),count_rows,range_rows});named.push_back({keys.back().c_str(),&lists.back()});
        rx->ReleaseLocalReference(key);
    }
    WireUILoadContext lc{r,named.data(),named.size(),loaded,&a,list_loaded,&a};WireHandle root=0;
    if(!a.failed&&(r->v->set_dispatch(r,event,&a)!=WIRE_OK||wire_ui_load_file(path,&lc,&root)!=WIRE_OK)){fprintf(stderr,"load failed\n");a.failed=true;}
    if(!a.failed&&!rx->CheckCondition())apply(a);
#ifndef WIRE_NATIVE_GTK4
    // Exercise the exact host/loader/Rexx dispatch/projection path, not a second application.
    auto h=a.handles.find("messages"),doc=a.handles.find("message");
    if(!a.failed&&(h==a.handles.end()||doc==a.handles.end()))a.failed=true;
    if(!a.failed&&wire_test_renderer_request_range(r,h->second,199900,100)!=WIRE_OK)a.failed=true;
    if(!a.failed&&wire_test_renderer_visible_count(r)!=100){fprintf(stderr,"visible count %zu\n",wire_test_renderer_visible_count(r));a.failed=true;}
    if(!a.failed&&wire_test_renderer_select_visible(r,h->second,99)!=WIRE_OK)a.failed=true;
    if(!a.failed){auto value=wire_test_renderer_property(r,doc->second,"value");if(!value||std::string(value)!="Selected message: message:199999"){fprintf(stderr,"projected: %s\n",value?value:"null");a.failed=true;}}
#endif
    if(!a.failed&&!rx->CheckCondition()&&r->v->run(r)!=WIRE_OK)a.failed=true;
    r->v->destroy(r);
    for(auto &s:sources)if(s.failed){fprintf(stderr,"source failure\n");a.failed=true;}
    return a.failed||rx->CheckCondition()?5:0;
}
static RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(wire_host_run,wire_host_run),REXX_LAST_ROUTINE()};
RexxPackageEntry wire_application_host_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"wire_application_host","0.1-dev46",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(wire_application_host);
