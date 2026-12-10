#include "wire_projection.h"
#include <cstdlib>
#include <iostream>
#define CHECK(x) do { if(!(x)){std::cerr<<"FAIL line "<<__LINE__<<": "<<#x<<"\n";std::exit(1);} }while(0)
struct Fake {
    bool active=false; int writes=0, failAt=-1; uint64_t rev=0, start=0; size_t count=0;
    std::vector<std::string> rows;
    WireRendererVTable vt{}; WireRenderer r{&vt,this};
    Fake() {
        vt.abi=WIRE_RENDERER_ABI;
        vt.set_projection_revision=[](WireRenderer* r,uint64_t rev,int valid){
            auto& f=*static_cast<Fake*>(r->impl);f.active=valid;f.rev=rev;return WIRE_OK;
        };
        vt.set_property=[](WireRenderer* r,WireHandle,const WireProperty*){
            auto& f=*static_cast<Fake*>(r->impl);CHECK(!f.active);
            return ++f.writes==f.failAt?WIRE_ESTATE:WIRE_OK;
        };
        vt.show_list_range=[](WireRenderer* r,WireHandle,uint64_t start,size_t count){
            auto& f=*static_cast<Fake*>(r->impl);CHECK(!f.active);++f.writes;f.start=start;f.count=count;f.rows.clear();return WIRE_OK;
        };
        vt.set_list_row_property=[](WireRenderer* r,WireHandle,const WireListRowProperty* p){
            auto& f=*static_cast<Fake*>(r->impl);CHECK(!f.active);if(++f.writes==f.failAt)return WIRE_ESTATE;
            if(std::string(p->key)=="from")f.rows.emplace_back(p->stable_id);
            return WIRE_OK;
        };
    }
};
const std::string snap="WIRE_REVISION|20\nWIRE_STATE|label|text|a|b\nWIRE_STATE|messages|itemCount|8800";
const std::string delta="WIRE_REVISION|21\nWIRE_PATCH|label|visible|true";
wire::Projection init(Fake& f) {
    wire::Projection p; p.nodes={{"label",{1,WIRE_LABEL}},{"messages",{2,WIRE_VIRTUAL_LIST}}};
    CHECK(p.apply(&f.r,snap,true));CHECK(p.accepts(20)&&f.active);return p;
}
int main(){
    {
        Fake f;auto p=init(f);CHECK(p.apply(&f.r,delta,false));CHECK(!p.accepts(20)&&p.accepts(21));
        auto writes=f.writes;CHECK(!p.apply(&f.r,snap,false));CHECK(f.writes==writes&&!f.active&&!p.committed());
        CHECK(!p.apply(&f.r,snap,true)); // monotonic watermark survives failure
        CHECK(p.apply(&f.r,delta,true));p.detach();CHECK(!p.accepts(21));
    }
    for(const auto* bad:{
        "WIRE_REVISION|+21\nWIRE_STATE|label|text|ok",
        "WIRE_REVISION|21junk\nWIRE_STATE|label|text|ok",
        "WIRE_REVISION|22\nWIRE_STATE|label|text|ok",
        "WIRE_REVISION|21\nWIRE_STATE|label|text|ok\nWIRE_STATE|missing|text|bad",
        "WIRE_REVISION|21\nWIRE_STATE|label|text|one\nWIRE_PATCH|label|text|two",
        "WIRE_REVISION|21\nWIRE_STATE|label|itemCount|200",
        "WIRE_REVISION|21\nWIRE_STATE|messages|itemCount|2147483648",
        "WIRE_REVISION|21\nWIRE_STATE|label|enabled|maybe",
        "WIRE_REVISION|21\nWIRE_STATE|label|text|bad\r",
        "WIRE_REVISION|21\nWIRE_REVISION|22"}){
        Fake f;auto p=init(f);auto writes=f.writes;
        CHECK(!p.apply(&f.r,bad,false));CHECK(f.writes==writes&&!p.accepts(20)&&!f.active);
    }
    {
        Fake f;auto p=init(f);f.failAt=f.writes+2;
        CHECK(!p.apply(&f.r,"WIRE_REVISION|21\nWIRE_STATE|label|text|one\nWIRE_STATE|label|visible|true",false));
        CHECK(p.revision()==20&&!p.accepts(20)&&!f.active);
        f.failAt=-1;CHECK(p.apply(&f.r,delta,true)&&p.accepts(21));
    }
    // Canonical fixture range scale and stable identity with embedded delimiters.
    {
        Fake f;auto p=init(f);CHECK(p.apply(&f.r,delta,false));
        wire::RangeDemand d;WireNativeEvent ev{"messages","RangeRequested","range","8700,100",21};
        CHECK(p.demand(ev,d)&&d.start==8700&&d.count==100);
        ev.detail_value="8700,101";CHECK(!p.demand(ev,d));
        ev.detail_value="8799,100";CHECK(p.demand(ev,d));
        ev.rendered_revision=20;CHECK(!p.demand(ev,d));
        const std::string good="WIRE_RANGE|messages|21|8799|1|8800\nWIRE_ROW|messages|0|494E424F587C343234327C38373338|61|62|";
        CHECK(p.applyRange(&f.r,good,d));CHECK(f.count==1&&f.rows.at(0)=="INBOX|4242|8738"&&p.accepts(21));
        for(const auto* bad:{
            "WIRE_RANGE|messages|20|8799|1|8800\nWIRE_ROW|messages|0|61|61|62|",
            "WIRE_RANGE|messages|21|8798|1|8800\nWIRE_ROW|messages|0|61|61|62|",
            "WIRE_RANGE|messages|21|8799|1|8800",
            "WIRE_RANGE|messages|21|8799|1|8800\nWIRE_ROW|messages|1|61|61|62|",
            "WIRE_RANGE|messages|21|8799|1|8800\nWIRE_ROW|messages|0|00|61|62|",
            "WIRE_RANGE|messages|21|8799|1|8800\nWIRE_ROW|messages|0|61|61|62|\nWIRE_ROW|messages|1|62|61|62|"}){
            auto writes=f.writes;CHECK(!p.applyRange(&f.r,bad,d));CHECK(f.writes==writes&&!p.committed());
            CHECK(p.apply(&f.r,delta,true));
        }
    }
    {
        Fake f;auto p=init(f);
        wire::RangeDemand d{"messages",20,8798,2};
        auto writes=f.writes;
        CHECK(!p.applyRange(&f.r,"WIRE_RANGE|messages|20|8798|2|8800\nWIRE_ROW|messages|0|61|61|62|\nWIRE_ROW|messages|1|61|61|62|",d));
        CHECK(f.writes==writes&&!f.active);
    }
    // v0.17 estate windows: metadata and rows share one projection commit.
    {
        Fake f;wire::Projection p;p.nodes={{"label",{1,WIRE_LABEL}},{"messages",{2,WIRE_VIRTUAL_LIST}}};
        const std::string initial="WIRE_REVISION|20\nWIRE_STATE|label|text|ready\nWIRE_STATE|label|visible|true\nWIRE_STATE|label|enabled|true\nWIRE_STATE|messages|visible|true\nWIRE_STATE|messages|enabled|true\nWIRE_STATE|messages|itemCount|200000\nWIRE_WINDOW|messages|20|0|1|200000|1\nWIRE_ROW|messages|0|61|62|63|";
        CHECK(p.apply(&f.r,initial,true,true));CHECK(f.active&&f.rows.at(0)=="a");
        WireNativeEvent ev{"messages","RangeRequested","range","199999,100",20};
        wire::RangeDemand d;CHECK(p.demand(ev,d));
        const std::string head="WIRE_REVISION|21\nWIRE_STATE|label|text|tail\nWIRE_STATE|label|visible|true\nWIRE_STATE|label|enabled|true\nWIRE_STATE|messages|visible|true\nWIRE_STATE|messages|enabled|true\nWIRE_STATE|messages|itemCount|200000\n";
        const std::string row="\nWIRE_ROW|messages|0|494E424F587C343234327C323030303030|61|62|";
        const std::string good=head+"WIRE_WINDOW|messages|21|199999|1|200000|100"+row;
        for(const auto& bad:std::vector<std::string>{
            head, "WIRE_REVISION|21\nWIRE_STATE|label|text|incomplete\nWIRE_STATE|messages|itemCount|200000\nWIRE_WINDOW|messages|21|199999|1|200000|100"+row,
            head+"WIRE_WINDOW|messages|21|199999|1|200000|100\nWIRE_ROW|messages|0|61|EDA080|62|",
            head+"WIRE_WINDOW|messages|20|199999|1|200000|100"+row,
            head+"WIRE_WINDOW|messages|21|199998|2|200000|100"+row,
            head+"WIRE_WINDOW|messages|21|199999|1|200000|1"+row,
            head+"WIRE_WINDOW|messages|21|199999|1|200000|100",
            head+"WIRE_WINDOW|messages|21|199999|2|200001|100"+row,
            good+row, good+"\nWIRE_STATE|label|text|bad"}){
            auto writes=f.writes;
            CHECK(!p.apply(&f.r,bad,false,true,&d));CHECK(f.writes==writes&&!f.active&&!p.committed());
            CHECK(p.apply(&f.r,initial,true,true));
        }
        f.failAt=f.writes+8; // native row write, after valid state and window preflight
        CHECK(!p.apply(&f.r,good,false,true,&d));CHECK(!p.committed()&&p.revision()==20&&!f.active);
        f.failAt=-1;CHECK(p.apply(&f.r,initial,true,true));
        CHECK(p.apply(&f.r,good,false,true,&d));CHECK(p.accepts(21)&&f.active&&f.start==199999&&f.count==1);
        CHECK(f.rows.at(0)=="INBOX|4242|200000");
        CHECK(!p.demand(ev,d)); // old native event is not relabelled
    }
    std::cout<<"PASS projection preflight, revision fence, stable identity, correlated bounded ranges, atomic estate windows, partial failure\n";
}
