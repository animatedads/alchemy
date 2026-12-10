#ifndef WIRE_PROJECTION_H
#define WIRE_PROJECTION_H
#include "wire_renderer.h"
#include "wire_utf8.h"
#include <charconv>
#include <algorithm>
#include <utility>
#include <climits>
#include <limits>
#include <sstream>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

// Local projection envelopes from the embedded ooRexx authority/estate adapter.
// Wire transport and admission remain outside this projection.
namespace wire {
inline bool number(const std::string& s, uint64_t& n) {
    if (s.empty()) return false;
    auto r = std::from_chars(s.data(), s.data()+s.size(), n);
    return r.ec == std::errc{} && r.ptr == s.data()+s.size();
}
inline std::vector<std::string> fields(const std::string& s, char sep='|') {
    std::vector<std::string> out;
    size_t start=0, end;
    while ((end=s.find(sep,start))!=std::string::npos) {
        out.push_back(s.substr(start,end-start)); start=end+1;
    }
    out.push_back(s.substr(start)); return out;
}
inline bool clean(const std::string& s) {
    return s.find_first_of("\r\n") == std::string::npos && s.find('\0') == std::string::npos;
}
inline bool unhex(const std::string& s, std::string& out) {
    if (s.size()%2) return false;
    out.clear();
    auto digit=[](char c)->int {
        if(c>='0'&&c<='9')return c-'0';
        if(c>='A'&&c<='F')return c-'A'+10;
        if(c>='a'&&c<='f')return c-'a'+10;
        return -1;
    };
    for(size_t i=0;i<s.size();i+=2) {
        int a=digit(s[i]), b=digit(s[i+1]);
        if(a<0||b<0||!(a||b))return false; // ABI strings cannot hold NUL
        out.push_back(static_cast<char>(16*a+b));
    }
    return true;
}
struct NodeRef { WireHandle handle; WireElementKind kind; uint64_t total=0; };
struct Change { std::string id, key, value; };
struct Row { std::string id, from, subject, date; };
struct RangeDemand { std::string id; uint64_t revision, start, count; };
struct Window { std::string id; uint64_t start=0,count=0,total=0,limit=0; std::vector<Row> rows; };
inline bool rowFields(const std::string& line,const std::string& id,size_t ordinal,Row& row) {
    auto f=fields(line);uint64_t offset;
    return clean(line)&&f.size()==7&&f[0]=="WIRE_ROW"&&f[1]==id&&
        number(f[2],offset)&&offset==ordinal&&unhex(f[3],row.id)&&!row.id.empty()&&row.id.size()<=1024&&
        unhex(f[4],row.from)&&unhex(f[5],row.subject)&&unhex(f[6],row.date)&&
        row.from.size()<=65535&&row.subject.size()<=65535&&row.date.size()<=65535&&
        validUtf8(row.id)&&validUtf8(row.from)&&validUtf8(row.subject)&&validUtf8(row.date);
}
class Projection {
    bool watermark_=false, committed_=false;
    uint64_t revision_=0;
public:
    std::unordered_map<std::string, NodeRef> nodes;
    bool committed() const { return committed_; }
    uint64_t revision() const { return revision_; }
    void detach() { committed_=false; nodes.clear(); } // retain watermark across F5
    bool accepts(uint64_t eventRevision) const {
        return committed_ && eventRevision==revision_;
    }
    bool fault(WireRenderer* r) {
        committed_=false;
        r->v->set_projection_revision(r, revision_, 0);
        return false;
    }
    bool apply(WireRenderer* r, const std::string& envelope, bool snapshot,
               bool estate=false,const RangeDemand* demand=nullptr) {
        if(demand&&(!estate||snapshot||!accepts(demand->revision)||!demand->count||demand->count>100||
            !nodes.count(demand->id)||nodes.at(demand->id).kind!=WIRE_VIRTUAL_LIST||
            demand->start>=nodes.at(demand->id).total))return fault(r);
        if(envelope.size()>48u*1024u*1024u||!validUtf8(envelope))return fault(r);
        std::istringstream lines(envelope);
        std::string line;
        uint64_t next;
        if (!std::getline(lines,line) || !clean(line)) return fault(r);
        auto header=fields(line);
        if(header.size()!=2 || header[0]!="WIRE_REVISION" || !number(header[1],next))
            return fault(r);
        if (snapshot ? (watermark_ && next<revision_) :
            (!committed_ || revision_==UINT64_MAX || next!=revision_+1))
            return fault(r);
        std::vector<Change> changes;
        std::unordered_set<std::string> seen, rowIds;
        std::unordered_map<std::string,uint64_t> totals;
        Window window;bool hasWindow=false;
        while(std::getline(lines,line)) {
            if(!clean(line))return fault(r);
            if(line.rfind("WIRE_WINDOW|",0)==0) {
                auto h=fields(line);uint64_t wrev;
                if(!estate||hasWindow||h.size()!=7||!nodes.count(h[1])||
                   nodes.at(h[1]).kind!=WIRE_VIRTUAL_LIST||!number(h[2],wrev)||wrev!=next||
                   !number(h[3],window.start)||!number(h[4],window.count)||
                   !number(h[5],window.total)||window.total>INT_MAX||!number(h[6],window.limit)||
                   !window.limit||window.limit>100||window.start>window.total||
                   window.count!=std::min(window.limit,window.total-window.start))return fault(r);
                window.id=h[1];hasWindow=true;
                if(demand&&(window.id!=demand->id||window.start!=demand->start||window.limit!=demand->count))return fault(r);
                continue;
            }
            if(hasWindow) {
                Row row;
                if(window.rows.size()>=window.count||!rowFields(line,window.id,window.rows.size(),row)||
                   !rowIds.insert(row.id).second)return fault(r);
                window.rows.push_back(std::move(row));continue;
            }
            auto p1=line.find('|'), p2=p1==std::string::npos?p1:line.find('|',p1+1);
            auto p3=p2==std::string::npos?p2:line.find('|',p2+1);
            if(p3==std::string::npos)return fault(r);
            auto type=line.substr(0,p1);
            Change c{line.substr(p1+1,p2-p1-1),line.substr(p2+1,p3-p2-1),line.substr(p3+1)};
            auto n=nodes.find(c.id);
            if((type!="WIRE_STATE"&&type!="WIRE_PATCH") || n==nodes.end()
                || !seen.insert(c.id+"|"+c.key).second)return fault(r);
            if(c.key=="itemCount") {
                uint64_t total;
                if(n->second.kind!=WIRE_VIRTUAL_LIST||!number(c.value,total)||total>INT_MAX)return fault(r);
                totals[c.id]=total;
            } else if(c.key=="visible"||c.key=="enabled") {
                if(c.value!="true"&&c.value!="false")return fault(r);
            } else if(c.key!="text"&&c.key!="label"&&c.key!="title")return fault(r);
            changes.push_back(std::move(c));
        }
        if(changes.empty())return fault(r);
        if(estate) {
            // This bridge sends complete canonical state at every revision.
            // Missing state cannot leave a stale previously visible property.
            for(const auto& n:nodes) {
                const auto& id=n.first;
                if(!seen.count(id+"|visible")||!seen.count(id+"|enabled")||
                   !seen.count(id+(n.second.kind==WIRE_VIRTUAL_LIST?"|itemCount":"|text")))
                    return fault(r);
            }
            for(const auto& c:changes)
                if(c.key!="visible"&&c.key!="enabled"&&
                   c.key!=(nodes.at(c.id).kind==WIRE_VIRTUAL_LIST?"itemCount":"text"))
                    return fault(r);
            size_t lists=0;
            for(const auto& n:nodes)if(n.second.kind==WIRE_VIRTUAL_LIST){
                ++lists;if(!hasWindow||window.id!=n.first)return fault(r);
            }
            if(lists>1||hasWindow!=(lists==1)||(demand&&!hasWindow))return fault(r);
            if(hasWindow&&(!totals.count(window.id)||totals.at(window.id)!=window.total||
               window.rows.size()!=window.count))return fault(r);
        }
        // All properties AND row membership are preflighted before native writes.
        // Stage the target revision while fenced, so old rows are discarded before
        // writing the replacement and the final publish does not discard new rows.
        committed_=false;
        if(r->v->set_projection_revision(r,next,0)!=WIRE_OK)return fault(r);
        for(const auto& c:changes) {
            WireProperty p{c.key.c_str(),c.value.c_str()};
            if(r->v->set_property(r,nodes.at(c.id).handle,&p)!=WIRE_OK)return fault(r);
        }
        if(hasWindow&&!writeWindow(r,nodes.at(window.id).handle,window.start,window.rows))return fault(r);
        if(r->v->set_projection_revision(r,next,1)!=WIRE_OK)return fault(r);
        for(const auto& c:changes)if(c.key=="itemCount")number(c.value,nodes.at(c.id).total);
        revision_=next; watermark_=committed_=true;
        return true;
    }
    bool demand(const WireNativeEvent& event, RangeDemand& out) const {
        if(!accepts(event.rendered_revision)||!event.source_id||!event.detail_key||
            std::string(event.detail_key)!="range"||!event.detail_value)return false;
        auto n=nodes.find(event.source_id);
        if(n==nodes.end()||n->second.kind!=WIRE_VIRTUAL_LIST)return false;
        auto f=fields(event.detail_value,',');
        uint64_t start,count;
        if(f.size()!=2||!number(f[0],start)||!number(f[1],count)||
            !count||count>100||start>=n->second.total)return false;
        out={event.source_id,event.rendered_revision,start,count};return true;
    }
    bool applyRange(WireRenderer* r, const std::string& envelope, const RangeDemand& demand) {
        if(!accepts(demand.revision))return false;
        if(envelope.size()>48u*1024u*1024u||!validUtf8(envelope))return fault(r);
        auto n=nodes.find(demand.id);
        if(n==nodes.end()||n->second.kind!=WIRE_VIRTUAL_LIST||demand.count<1||
            demand.count>100||demand.start>=n->second.total)return fault(r);
        std::istringstream lines(envelope);
        std::string line; uint64_t rev,start,count,total;
        if(!std::getline(lines,line)||!clean(line))return fault(r);
        auto h=fields(line);
        if(h.size()!=6||h[0]!="WIRE_RANGE"||h[1]!=demand.id||
            !number(h[2],rev)||rev!=revision_||!number(h[3],start)||start!=demand.start||
            !number(h[4],count)||!number(h[5],total)||total!=n->second.total||
            count!=std::min(demand.count,total-start))return fault(r);
        std::vector<Row> rows;
        std::unordered_set<std::string> ids;
        while(std::getline(lines,line)) {
            if(!clean(line)||rows.size()>=count)return fault(r);
            Row row;
            if(!rowFields(line,demand.id,rows.size(),row)||!ids.insert(row.id).second)return fault(r);
            rows.push_back(std::move(row));
        }
        if(rows.size()!=count)return fault(r);
        auto handle=n->second.handle;
        fault(r);
        if(!writeWindow(r,handle,start,rows))return fault(r);
        if(r->v->set_projection_revision(r,revision_,1)!=WIRE_OK)return fault(r);
        committed_=true;return true;
    }
private:
    static bool writeWindow(WireRenderer* r,WireHandle handle,uint64_t start,const std::vector<Row>& rows) {
        if(r->v->show_list_range(r,handle,start,rows.size())!=WIRE_OK)return false;
        for(const auto& row:rows) {
            const char* keys[]={"from","subject","date"};
            const std::string* vals[]={&row.from,&row.subject,&row.date};
            for(size_t i=0;i<3;++i) {
                WireListRowProperty p{row.id.c_str(),keys[i],vals[i]->c_str()};
                if(r->v->set_list_row_property(r,handle,&p)!=WIRE_OK)return false;
            }
        }
        return true;
    }

};
}
#endif
