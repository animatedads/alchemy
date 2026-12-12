#define NOMINMAX
#define UNICODE
#include <windows.h>
#include <commctrl.h>
#include <filesystem>
#include <fstream>
#include <sstream>
#include "wire_windows_renderer.h"
#include "wire_windows_rexx_host.h"
#include "wire_projection.h"

struct App {
    WireWindowsRexxHost rexx;
    WireRenderer* renderer{};
    wire::Projection projection;
    bool estateQualification=false;
};
static std::wstring appDir() {
    wchar_t path[MAX_PATH]; GetModuleFileNameW(nullptr,path,MAX_PATH);
    auto dir=std::filesystem::path(path).parent_path();
    // Stage-app places the executable in bin/, not the application root.
    if(dir.filename()==L"bin")dir=dir.parent_path();
    return dir.wstring();
}
static bool materialize(App& a,const std::filesystem::path& file,std::string& error) {
    a.projection.detach();
    std::ifstream legacy;
    std::istringstream estate;
    std::istream* in=nullptr;
    if(a.estateQualification){
        std::string result;
        if(!a.rexx.dispatch("WIRE.SYSTEM","Definition",nullptr,nullptr,a.projection.revision(),result,error))return false;
        estate.str(result);in=&estate;
    }else{
        legacy.open(file);in=&legacy;
        if(!legacy){error="semantic definition missing";return false;}
    }
    const std::unordered_map<std::string,WireElementKind> kinds{
        {"WINDOW",WIRE_WINDOW},{"LABEL",WIRE_LABEL},{"BUTTON",WIRE_BUTTON},
        {"TEXT_INPUT",WIRE_TEXT_INPUT},{"VIRTUAL_LIST",WIRE_VIRTUAL_LIST},
        {"STACK",WIRE_STACK},{"SPLIT",WIRE_SPLIT},{"SCROLL",WIRE_SCROLL},{"DOCUMENT",WIRE_DOCUMENT}};
    struct Definition { std::string id,parent,text,input;WireElementKind kind; };
    std::vector<Definition> defs;
    std::unordered_map<std::string,WireElementKind> seen;
    std::string line;
    while(std::getline(*in,line)) {
        if(!line.empty()&&line.back()=='\r')line.pop_back();
        if(line.empty()||line[0]=='#')continue;
        auto f=wire::fields(line);
        if(f.size()<4||f.size()>5||f[0].empty()||seen.count(f[0])||!kinds.count(f[1])||!wire::clean(line)||!wire::validUtf8(line)){
            error="invalid semantic definition";return false;
        }
        auto k=kinds.at(f[1]);
        if((defs.empty()&&(k!=WIRE_WINDOW||!f[2].empty()))||
            (!defs.empty()&&(k==WIRE_WINDOW||!seen.count(f[2])))){
            error="invalid semantic parent";return false;
        }
        std::string input=f.size()==5?f[4]:"";
        if(!input.empty()&&(k!=WIRE_BUTTON||!seen.count(input)||seen.at(input)!=WIRE_TEXT_INPUT)){
            error="invalid action input binding";return false;
        }
        seen.emplace(f[0],k);defs.push_back({f[0],f[2],f[3],input,k});
    }
    if(defs.empty()){error="empty semantic definition";return false;}
    WireHandle next=1;
    for(const auto& d:defs) {
        auto parent=d.parent.empty()?0:a.projection.nodes.at(d.parent).handle;
        auto h=next++;
        auto* r=a.renderer;
        if(r->v->create(r,h,d.kind,parent)!=WIRE_OK){error="renderer create failed";return false;}
        a.projection.nodes.emplace(d.id,wire::NodeRef{h,d.kind});
        WireProperty sid{"semanticId",d.id.c_str()},text{d.kind==WIRE_WINDOW?"title":"text",d.text.c_str()};
        if(r->v->set_property(r,h,&sid)!=WIRE_OK||(!d.text.empty()&&r->v->set_property(r,h,&text)!=WIRE_OK)){
            error="renderer definition property failed";return false;
        }
        if(!d.input.empty()){
            WireProperty input{"actionInput",d.input.c_str()};
            if(r->v->set_property(r,h,&input)!=WIRE_OK){error="renderer input binding failed";return false;}
        }
    }
    return true;
}
static bool syncAuthoritativeState(App& a,std::string& error) {
    std::string result;
    if(!a.rexx.dispatch("WIRE.SYSTEM","Snapshot",nullptr,nullptr,a.projection.revision(),result,error))return false;
    if(!a.projection.apply(a.renderer,result,true,a.estateQualification)){error="authoritative snapshot rejected";return false;}
    return true;
}
static void dispatch(void* ctx,const WireNativeEvent* event) {
    auto& a=*static_cast<App*>(ctx);
    if(!event||!event->source_id||!event->trigger||!a.projection.accepts(event->rendered_revision))return;
    const bool range=std::string(event->trigger)=="RangeRequested";
    wire::RangeDemand demand;
    if(range&&!a.projection.demand(*event,demand))return;
    std::string result,error;
    if(!a.rexx.dispatch(event->source_id,event->trigger,event->detail_key,event->detail_value,
                        event->rendered_revision,result,error)) {
        a.projection.fault(a.renderer);return;
    }
    if(a.estateQualification)a.projection.apply(a.renderer,result,false,true,range?&demand:nullptr);
    else if(range)a.projection.applyRange(a.renderer,result,demand);
    else a.projection.apply(a.renderer,result,false);
    // Failure returns the renderer to its lifecycle loop. Never display raw
    // server responses or keep a partially written projection actionable.
}
static bool buildProjection(App& app,const std::filesystem::path& def,std::string& error) {
    app.renderer=wire_windows_renderer_create();
    if(!app.renderer){error="renderer creation failed";return false;}
    if(app.renderer->v->abi!=WIRE_RENDERER_ABI){error="renderer ABI mismatch";return false;}
    return materialize(app,def,error)&&syncAuthoritativeState(app,error)&&
        app.renderer->v->set_dispatch(app.renderer,dispatch,&app)==WIRE_OK;
}
int WINAPI wWinMain(HINSTANCE,HINSTANCE,PWSTR args,int) {
    InitCommonControls(); App app; std::string error;
    const std::wstring mode=args?args:L"";
    if(mode==L"--estate-qualification")app.estateQualification=true;
    else if(!mode.empty()){MessageBoxW(nullptr,L"Unknown option. Use --estate-qualification or no option.",L"Wire UI",MB_ICONERROR);return 2;}
    if(!app.rexx.start(appDir(),error,app.estateQualification)){MessageBoxA(nullptr,error.c_str(),"Wire UI ooRexx startup",MB_ICONERROR);return 10;}
    auto def=std::filesystem::path(appDir())/L"definitions"/L"windows-qualification.wiredef";
    for(;;) {
        if(!buildProjection(app,def,error)){
            if(app.renderer)app.renderer->v->destroy(app.renderer);
            MessageBoxA(nullptr,error.c_str(),"Wire projection",MB_ICONERROR);return 4;
        }
        auto rc=app.renderer->v->run(app.renderer);
        app.renderer->v->destroy(app.renderer);app.renderer=nullptr;app.projection.detach();
        if(rc==WIRE_REPROJECT)continue;
        return rc==WIRE_OK?0:5;
    }
}
