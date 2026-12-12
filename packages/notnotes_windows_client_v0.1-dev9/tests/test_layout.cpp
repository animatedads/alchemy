#include "wire_layout.h"
#include <cstdlib>
#include <iostream>
#define CHECK(x) do { if(!(x)){std::cerr<<"FAIL "<<__LINE__<<": "<<#x<<"\n";std::exit(1);} }while(0)
int main() {
    std::vector<wire::LayoutItem> items={{true,false,28},{true,false,36},{true,false,28},{true,true,160},{true,false,28}};
    for(int w:{0,1,20,320,900,1920}) for(int h:{0,1,100,300,650,1080}) {
        for(int wanted:{-1,0,35,100000}) {
            auto p=wire::planLayout(items,w,h,wanted);
            CHECK(p.rects.size()==items.size()); CHECK(p.scroll>=0);
            CHECK(p.scroll<=std::max(0,p.contentHeight-h));
            CHECK(p.rects[0].y==16-p.scroll);
            for(std::size_t i=0;i<items.size();++i) {
                auto r=p.rects[i]; CHECK(r.x>=0&&r.width>=0&&r.x+r.width<=w);
                CHECK(r.height>=items[i].minimumHeight);
                if(i) CHECK(r.y==p.rects[i-1].y+p.rects[i-1].height+8);
            }
            CHECK(p.rects.back().y+p.rects.back().height+16==p.contentHeight-p.scroll);
            if(wanted==100000&&p.contentHeight>=h) CHECK(p.contentHeight-p.scroll==h);
            if(h>=p.contentHeight) CHECK(p.scroll==0);
        }
    }
    auto large=wire::planLayout(items,900,650,0);
    CHECK(large.contentHeight==650&&large.rects[3].height>160);
    items[1].visible=false;
    auto hidden=wire::planLayout(items,900,650,0);
    CHECK(hidden.rects[1].height==0&&hidden.rects[2].y==hidden.rects[0].y+28+8);
    CHECK(hidden.rects[3].height==large.rects[3].height+44);
    auto two=wire::planLayout({{true,true,160},{true,true,160}},600,601,0);
    CHECK(two.contentHeight==601&&two.rects[0].height+two.rects[1].height==561);
    auto empty=wire::planLayout({{false,true,160}},100,100,100);
    CHECK(empty.contentHeight==0&&empty.scroll==0&&empty.rects[0].height==0);
    std::cout<<"PASS ordered layout, resizing, hidden controls, flexible collections and scroll bounds\n";
}
