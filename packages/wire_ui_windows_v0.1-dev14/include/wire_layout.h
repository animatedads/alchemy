#ifndef WIRE_LAYOUT_H
#define WIRE_LAYOUT_H
#include <algorithm>
#include <cstddef>
#include <vector>

namespace wire {
// Native presentation policy only. Input order is the materialisation order;
// no application identity, business state or toolkit handle enters the planner.
struct LayoutItem { bool visible; bool flexible; int minimumHeight; };
struct LayoutRect { int x=0,y=0,width=0,height=0; };
struct LayoutPlan { std::vector<LayoutRect> rects; int contentHeight=0, scroll=0; };
inline LayoutPlan planLayout(const std::vector<LayoutItem>& items,int width,int height,int requestedScroll) {
    constexpr int margin=16,gap=8;
    LayoutPlan p; p.rects.resize(items.size());
    width=std::max(0,width); height=std::max(0,height);
    int fixed=2*margin,flex=0,visible=0;
    for(const auto& item:items) if(item.visible) {
        fixed+=std::max(1,item.minimumHeight); ++visible;
        if(item.flexible) ++flex;
    }
    if(!visible) return p;
    fixed+=(visible-1)*gap;
    int spare=flex?std::max(0,height-fixed):0;
    p.contentHeight=fixed+spare;
    p.scroll=std::clamp(requestedScroll,0,std::max(0,p.contentHeight-height));
    int y=margin-p.scroll;
    int x=std::min(margin,width/2);
    for(std::size_t i=0;i<items.size();++i) {
        const auto& item=items[i]; if(!item.visible) continue;
        int h=std::max(1,item.minimumHeight);
        if(item.flexible) { int share=spare/flex; h+=share; spare-=share; --flex; }
        p.rects[i]={x,y,std::max(0,width-2*x),h}; y+=h+gap;
    }
    return p;
}
}
#endif
