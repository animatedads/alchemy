// SDK smoke: actual embedded CallProgram; no Win32 claims.
#include "wire_windows_rexx_host.h"
#include <filesystem>
#include <iostream>
#include <stdexcept>
int main(int argc,char** argv){
    if(argc!=2)return 2;
    WireWindowsRexxHost host;std::string error,result;
    if(!host.start(std::filesystem::path(argv[1]).wstring(),error,true)){
        std::cerr<<error<<"\n";return 1;
    }
    auto invoke=[&](const char* source,const char* trigger,uint64_t rev){
        if(!host.dispatch(source,trigger,"","",rev,result,error))throw std::runtime_error(error);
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
    }catch(const std::exception& ex){std::cerr<<ex.what()<<"\n";return 8;}
    std::cout<<"PASS actual embedded estate host CallProgram, resident resnapshot and revision fence\n";
}
