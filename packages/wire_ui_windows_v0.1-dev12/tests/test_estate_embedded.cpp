// SDK smoke: actual embedded CallProgram; no Win32 claims.
#include "wire_windows_rexx_host.h"
#include "wire_projection.h"
#include <filesystem>
#include <iostream>
#include <stdexcept>
int main(int argc,char** argv){
    if(argc!=2)return 2;
    WireWindowsRexxHost host;std::string error,result;
    if(!host.start(std::filesystem::path(argv[1]).wstring(),error,true)){
        std::cerr<<error<<"\n";return 1;
    }
    auto invoke=[&](const char* source,const char* trigger,uint64_t rev,const char* key="",const char* value=""){
        if(!host.dispatch(source,trigger,key,value,rev,result,error))throw std::runtime_error(error);
        return result;
    };
    try{
        if(invoke("WIRE.SYSTEM","Definition",0).find("inspect|BUTTON|workspace|")==std::string::npos)return 3;
        auto snap=invoke("WIRE.SYSTEM","Snapshot",0);
        auto rev=std::stoull(snap.substr(14,snap.find('\n')-14));
        if(snap.find("No command submitted")==std::string::npos)return 4;
        auto next=invoke("inspect","Click",rev);
        if(next.find("WIRE_REVISION|"+std::to_string(rev+1)+"\n")!=0||next.find("Server accepted workspace revision")==std::string::npos)return 5;
        if(invoke("inspect","Click",rev)!="WIRE_ACTION_REJECTED")return 6;
        if(invoke("WIRE.SYSTEM","Snapshot",rev+1)!=next)return 7;
        // Feed actual Rexx output into the same C++ projection as the native host.
        struct ProjectionProbe { bool active=false;int rowCount=0;uint64_t start=0;
          std::string last; } probe;
        WireRendererVTable vt{};WireRenderer renderer{&vt,&probe};
        vt.set_projection_revision=[](WireRenderer* r,uint64_t,int valid){static_cast<ProjectionProbe*>(r->impl)->active=valid;return WIRE_OK;};
        vt.set_property=[](WireRenderer* r,WireHandle,const WireProperty*){return static_cast<ProjectionProbe*>(r->impl)->active?WIRE_ESTATE:WIRE_OK;};
        vt.show_list_range=[](WireRenderer* r,WireHandle,uint64_t start,size_t){auto& p=*static_cast<ProjectionProbe*>(r->impl);if(p.active)return WIRE_ESTATE;p.start=start;p.rowCount=0;p.last.clear();return WIRE_OK;};
        vt.set_list_row_property=[](WireRenderer* r,WireHandle,const WireListRowProperty* row){auto& p=*static_cast<ProjectionProbe*>(r->impl);if(p.active)return WIRE_ESTATE;if(std::string(row->key)=="from"){++p.rowCount;p.last=row->stable_id;}return WIRE_OK;};
        wire::Projection projection;
        projection.nodes={{"workspace",{1,WIRE_WINDOW}},{"status",{2,WIRE_LABEL}},{"inspect",{3,WIRE_BUTTON}},{"messages",{4,WIRE_VIRTUAL_LIST}}};
        if(!projection.apply(&renderer,next,true,true)||probe.rowCount!=40)return 9;
        rev=projection.revision();
        WireNativeEvent range{"messages","RangeRequested","range","199950,100",rev};wire::RangeDemand demand;
        if(!projection.demand(range,demand))return 10;
        auto tail=invoke("messages","RangeRequested",rev,"range","199950,100");
        if(!projection.apply(&renderer,tail,false,true,&demand)||probe.start!=199950||probe.rowCount!=50||probe.last!="INBOX|4242|200000")return 11;
        rev=projection.revision();
        auto selected=invoke("messages","SelectionChanged",rev,"identity",probe.last.c_str());
        if(!projection.apply(&renderer,selected,false,true)||selected.find("Server selected INBOX|4242|200000")==std::string::npos)return 12;
        if(invoke("WIRE.SYSTEM","Snapshot",projection.revision())!=selected)return 13;
    }catch(const std::exception& ex){std::cerr<<ex.what()<<"\n";return 8;}
    std::cout<<"PASS actual embedded estate host CallProgram, atomic real server collection window, stable selection and resident resnapshot\n";
}
