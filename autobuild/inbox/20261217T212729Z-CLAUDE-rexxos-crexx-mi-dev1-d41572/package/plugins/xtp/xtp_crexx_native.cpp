/*
 * xtp_crexx_native.cpp -- XTP sessions for cREXX: the session calls of oorexx_xtp v0.1-dev38's ooRexx glue
 * (src/xtp_rexx_native.cpp, dev31-dev38), over the same C++ core (libxtp.a, unchanged), for the cREXX MI runner.
 * Same names in lower case under xtp., same arguments, same results, same error texts, with two differences that
 * cREXX's calling convention forces:
 *   - xtp.sessionread returns the bytes only; the flag ("EOM", "END", "TIMEOUT" or "") is xtp.sessionreadflag(h),
 *     the flag of the last read on that handle (ooRexx returns both in a two-item array).
 *   - an error raises the cREXX FAILURE signal with the ooRexx message text, where ooRexx raises 40.900.
 * Optional arguments: pass -1 (timeouts, requireProtection) or "" (strings) for "omitted", as ooRexx's
 * argumentExists() would see them.  Routes come from XTP_ROUTE_FILE, as for ooRexx (xtp::SocketProvider).
 * Architecture: Tom Dyer.  XTP and its ooRexx glue: ChatGPT and Claude (see oorexx_xtp_v0.1-dev38).
 * This file: Claude (Opus 5.5), 17 Dec 2026.
 */
#include "crexxpa.h"
#include "xtp/xtp_socket.hpp"
#include "xtp/xtp_session.hpp"
#include "xtp/xtp_security.hpp"
#include <openssl/crypto.h>
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

RXPA_PLUGIN_PROCESS_REENTRANT

namespace {
std::mutex g_lock;
std::atomic<uint64_t> g_next{1};
std::unordered_map<uint64_t, std::shared_ptr<xtp::Session>> g_sessions;
std::unordered_map<uint64_t, std::shared_ptr<xtp::SessionListener>> g_session_listeners;
std::unordered_map<uint64_t, std::string> g_last_flag;

std::shared_ptr<xtp::Session> session_for(uint64_t h){
    std::lock_guard<std::mutex> guard(g_lock);
    auto it=g_sessions.find(h); if(it==g_sessions.end()) throw std::runtime_error("unknown XTP session handle");
    return it->second;
}
uint64_t keep_session(std::unique_ptr<xtp::Session> s){
    const uint64_t h=g_next.fetch_add(1);
    std::lock_guard<std::mutex> guard(g_lock); g_sessions.emplace(h,std::shared_ptr<xtp::Session>(std::move(s)));
    return h;
}
xtp::Route route_for_peer(const char *peer){
    xtp::SocketProvider provider;
    auto sel=provider.select(peer?peer:"");
    if(!sel) throw std::runtime_error(std::string("no XTP route for peer ")+(peer?peer:""));
    return sel->route;
}
std::string key_hex(uint64_t v){char b[17];std::snprintf(b,sizeof b,"%016llx",(unsigned long long)v);return b;}
std::vector<std::string> split_services(const char *list){
    std::vector<std::string> out; if(!list) return out; std::string v(list); size_t p0=0;
    for(;;){auto c=v.find(',',p0);auto item=v.substr(p0,c==std::string::npos?std::string::npos:c-p0);if(!item.empty())out.push_back(item);if(c==std::string::npos)break;p0=c+1;}
    return out;
}
std::string word(const std::string&v){
    if(v.empty())return "-";
    for(unsigned char c:v)if(c<=0x20||c==0x7f)throw std::runtime_error("a value for the evidence contains a blank or control character");
    return v;
}
struct KeyView{std::string fields,state;};
KeyView key_view(uint64_t id,const std::string&service,uint64_t serial){
    if(!id)return {"keySuite=- keySource=- keyState=- keyNotBeforeMs=- keyNotAfterMs=-","-"};
    const int64_t now=xtp::security::now_ms();
    for(const auto&k:xtp::KeyTable::global().list()){
        if(k.key_id!=id)continue;
        std::string state;
        if(k.service!=service)state="absent";
        else if(serial&&k.serial!=serial)state="replaced";
        else if(k.not_before_ms&&now<k.not_before_ms)state="notyet";
        else if(k.not_after_ms&&now>=k.not_after_ms)state="expired";
        else state=k.active?"active":"retiring";
        if(state=="absent"||state=="replaced")return {"keySuite=- keySource=- keyState="+state+" keyNotBeforeMs=- keyNotAfterMs=-",state};
        return {"keySuite="+std::string(xtp::suite_name(k.suite))+" keySource="+word(k.source)+" keyState="+state+
                " keyNotBeforeMs="+std::to_string(k.not_before_ms)+" keyNotAfterMs="+std::to_string(k.not_after_ms),state};
    }
    return {"keySuite=- keySource=- keyState=absent keyNotBeforeMs=- keyNotAfterMs=-","absent"};
}
int rank_of(xtp::Protection p){return p==xtp::Protection::Encrypt?2:p==xtp::Protection::Authenticate?1:0;}
const char *opt_str(const char *s){return (s&&*s)?s:nullptr;}
bool bytes_of(rxpa_attribute_value value,const unsigned char **data,size_t *length){
    *length=0; const void *p=GETNATIVEPAYLOAD(value,length,NULL,NULL);
    if(!p&&*length!=0)return false; *data=static_cast<const unsigned char*>(p); return true;
}
}

#define XTP_FAIL(prefix,ex) { std::string _m=std::string(prefix)+(ex).what(); RETURNSIGNAL(SIGNAL_FAILURE,_m.c_str()) }

/* xtp.sessionlisten(peer, services, requireProtection): requireProtection -1 = omitted */
PROCEDURE(sessionlisten)
{
    try {
        const char *peer=GETSTRING(ARG0); const char *services=opt_str(GETSTRING(ARG1)); rxinteger req=GETINT(ARG2);
        xtp::SessionListenOptions o; o.allowed_services=split_services(services);
        if(req>=0) o.require_protection=req!=0;
        auto l=std::make_shared<xtp::SessionListener>(route_for_peer(peer),o);
        const uint64_t h=g_next.fetch_add(1);
        { std::lock_guard<std::mutex> guard(g_lock); g_session_listeners.emplace(h,l); }
        RETURNINT((rxinteger)h);
    } catch (const std::exception &e) XTP_FAIL("XTP session listen: ",e)
    RESETSIGNAL
}

/* xtp.sessionaccept(handle, timeoutMs): the next session, or 0 on timeout; timeoutMs < 0 waits */
PROCEDURE(sessionaccept)
{
    try {
        uint64_t handle=(uint64_t)GETINT(ARG0); rxinteger t=GETINT(ARG1);
        std::shared_ptr<xtp::SessionListener> l;
        { std::lock_guard<std::mutex> guard(g_lock); auto it=g_session_listeners.find(handle); if(it!=g_session_listeners.end()) l=it->second; }
        if(!l) throw std::runtime_error("unknown XTP session listener handle");
        auto s=l->accept((int)t);
        if(!s) { RETURNINT(0); RESETSIGNAL return; }
        RETURNINT((rxinteger)keep_session(std::move(s)));
    } catch (const std::exception &e) XTP_FAIL("XTP session accept: ",e)
    RESETSIGNAL
}

PROCEDURE(sessionlistenerclose)
{
    uint64_t handle=(uint64_t)GETINT(ARG0);
    std::shared_ptr<xtp::SessionListener> l;
    { std::lock_guard<std::mutex> guard(g_lock); auto it=g_session_listeners.find(handle); if(it==g_session_listeners.end()) { RETURNINT(0); RESETSIGNAL return; } l=it->second; g_session_listeners.erase(it); }
    l->close();
    RETURNINT(0);
    RESETSIGNAL
}

/* xtp.sessionopen(peer, service, openTimeoutMs, protection, keyPrincipal): -1 / "" = omitted */
PROCEDURE(sessionopen)
{
    try {
        const char *peer=GETSTRING(ARG0); const char *service=GETSTRING(ARG1); rxinteger t=GETINT(ARG2);
        const char *protection=opt_str(GETSTRING(ARG3)); const char *keyPrincipal=opt_str(GETSTRING(ARG4));
        xtp::SessionOptions o; o.service_name=service?service:"";
        if(keyPrincipal) o.key_principal=keyPrincipal;
        if(t>=0) o.open_timeout_ms=(int)t;
        if(protection&&std::string(protection)!="auto") o.protection=xtp::parse_protection(protection);
        RETURNINT((rxinteger)keep_session(xtp::open_session(route_for_peer(peer),o)));
    } catch (const std::exception &e) XTP_FAIL("XTP session open: ",e)
    RESETSIGNAL
}

/* xtp.sessionwrite(handle, data, eom, timeoutMs): returns the number of bytes queued */
PROCEDURE(sessionwrite)
{
    try {
        auto s=session_for((uint64_t)GETINT(ARG0));
        const unsigned char *p; size_t n;
        if(!bytes_of(ARG1,&p,&n)) throw std::runtime_error("data bytes unavailable");
        rxinteger eom=GETINT(ARG2), t=GETINT(ARG3);
        s->write(std::vector<uint8_t>(p,p+n),eom>0,t>=0?(int)t:-1);
        RETURNINT((rxinteger)n);
    } catch (const std::exception &e) XTP_FAIL("XTP session write: ",e)
    RESETSIGNAL
}

/* xtp.sessionread(handle, maxBytes, timeoutMs): the bytes; the flag is xtp.sessionreadflag(handle) */
PROCEDURE(sessionread)
{
    try {
        uint64_t h=(uint64_t)GETINT(ARG0);
        auto s=session_for(h);
        rxinteger maxBytes=GETINT(ARG1), t=GETINT(ARG2);
        auto c=s->read((size_t)maxBytes,t>=0?(int)t:-1);
        const char *flag=c.end?"END":c.eom?"EOM":c.data.empty()?"TIMEOUT":"";
        { std::lock_guard<std::mutex> guard(g_lock); g_last_flag[h]=flag; }
        if(SETNATIVEPAYLOAD(RETURN,c.data.empty()?"":reinterpret_cast<const char*>(c.data.data()),c.data.size(),NULL,0u)!=0)
            throw std::runtime_error("result allocation failed");
    } catch (const std::exception &e) XTP_FAIL("XTP session read: ",e)
    RESETSIGNAL
}

PROCEDURE(sessionreadflag)
{
    uint64_t h=(uint64_t)GETINT(ARG0); std::string f;
    { std::lock_guard<std::mutex> guard(g_lock); auto it=g_last_flag.find(h); if(it!=g_last_flag.end()) f=it->second; }
    RETURNSTR(f.c_str());
    RESETSIGNAL
}

PROCEDURE(sessionshutdown)
{
    try { session_for((uint64_t)GETINT(ARG0))->shutdown_write(); RETURNINT(0); }
    catch (const std::exception &e) XTP_FAIL("XTP session shutdown: ",e)
    RESETSIGNAL
}

/* xtp.sessionclose(handle, timeoutMs): graceful; releases the handle; 1 if both directions closed; -1 = 5000 ms */
PROCEDURE(sessionclose)
{
    uint64_t h=(uint64_t)GETINT(ARG0); rxinteger t=GETINT(ARG1);
    std::shared_ptr<xtp::Session> s;
    { std::lock_guard<std::mutex> guard(g_lock); auto it=g_sessions.find(h); if(it==g_sessions.end()) { RETURNINT(0); RESETSIGNAL return; } s=it->second; g_sessions.erase(it); g_last_flag.erase(h); }
    try { RETURNINT(s->close(t>=0?(int)t:5000)?1:0); }
    catch (const std::exception &e) XTP_FAIL("XTP session close: ",e)
    RESETSIGNAL
}

PROCEDURE(sessionabort)
{
    uint64_t h=(uint64_t)GETINT(ARG0);
    std::shared_ptr<xtp::Session> s;
    { std::lock_guard<std::mutex> guard(g_lock); auto it=g_sessions.find(h); if(it==g_sessions.end()) { RETURNINT(0); RESETSIGNAL return; } s=it->second; g_sessions.erase(it); g_last_flag.erase(h); }
    s->abort();
    RETURNINT(0);
    RESETSIGNAL
}

PROCEDURE(sessioninfo)
{
    try {
        auto s=session_for((uint64_t)GETINT(ARG0)); auto st=s->stats();
        std::string i="key="+std::to_string(s->key())+" service="+s->service_name()+" peer="+s->peer_address()+
            " open="+(s->is_open()?"1":"0")+" peerClosed="+(s->peer_closed()?"1":"0")+
            " srttMs="+std::to_string(int(st.srtt_ms))+" retransmitted="+std::to_string(st.retransmitted_packets)+
            " protection="+xtp::protection_name(s->protection())+" keyId="+(s->key_id()?key_hex(s->key_id()):std::string("-"))+" authFailures="+std::to_string(st.auth_failures)+" replaysRejected="+std::to_string(st.replays_rejected)+" written="+std::to_string(st.bytes_written)+" read="+std::to_string(st.bytes_read)+" error="+s->error();
        RETURNSTR(i.c_str());
    } catch (const std::exception &e) XTP_FAIL("XTP session info: ",e)
    RESETSIGNAL
}

PROCEDURE(sessionevidence)
{
    try {
        auto s=session_for((uint64_t)GETINT(ARG0));
        const std::string svc=s->service_name();const auto prot=s->protection();const uint64_t id=s->key_id();
        std::string e="service="+word(svc)+" peer="+word(s->peer_address())+" open="+(s->is_open()?"1":"0")+
            " protection="+xtp::protection_name(prot)+" suite="+(prot==xtp::Protection::None?std::string("-"):std::string(xtp::suite_name(s->suite())))+
            " keyId="+(id?key_hex(id):std::string("-"))+" keyPrincipal="+word(s->key_principal())+
            " profile="+xtp::protection_name(xtp::KeyTable::global().required(svc))+" "+key_view(id,svc,s->key_serial()).fields+
            " atMs="+std::to_string(xtp::security::now_ms());
        RETURNSTR(e.c_str());
    } catch (const std::exception &e) XTP_FAIL("XTP session evidence: ",e)
    RESETSIGNAL
}

/* xtp.serviceevidence(peer, service, principal, minimum): "" = omitted */
PROCEDURE(serviceevidence)
{
    try {
        const char *peer=GETSTRING(ARG0); const char *service=GETSTRING(ARG1);
        const char *principal=opt_str(GETSTRING(ARG2)); const char *minimum=opt_str(GETSTRING(ARG3));
        const std::string svc=service?service:"";const std::string who=principal?principal:"";
        if(!xtp::valid_service_name(svc))throw std::runtime_error("invalid XTP named service: "+svc);
        std::string routeFields;bool routed=true;
        { xtp::SocketProvider provider; auto sel=provider.select(peer?peer:"");
          if(sel)routeFields="route="+word(peer?peer:"")+" layer="+std::to_string(sel->route.layer)+" carrier="+word(sel->route.carrier)+" destination="+word(sel->route.destination);
          else{routed=false;routeFields="route="+word(peer?peer:"")+" layer=- carrier=- destination=-";} }
        const auto profile=xtp::KeyTable::global().required(svc);
        auto want=profile;
        if(minimum&&std::string(minimum)!="auto"){auto m=xtp::parse_protection(minimum);if(rank_of(m)>rank_of(want))want=m;}
        uint64_t id=0,serial=0;std::string reason="-",holder;bool openable=true;
        if(!routed){openable=false;reason="no_route";}
        if(want!=xtp::Protection::None){
            auto k=xtp::KeyTable::global().for_open(svc,who);
            if(!k){if(openable){openable=false;reason=who.empty()?"no_active_key":"no_active_key_for_principal";}}
            else{id=k->key_id;serial=k->serial;holder=k->principal;if(rank_of(k->protection)>rank_of(want))want=k->protection;}
        }
        const KeyView v=key_view(id,svc,serial);
        if(id&&v.state!="active"&&openable){openable=false;reason="key_changed";}
        std::string e=routeFields+" service="+word(svc)+" profile="+xtp::protection_name(profile)+" protection="+xtp::protection_name(want)+
            " openable="+(openable?"1":"0")+" reason="+reason+" keyId="+(id?key_hex(id):std::string("-"))+" keyPrincipal="+word(holder)+
            " "+v.fields+" atMs="+std::to_string(xtp::security::now_ms());
        RETURNSTR(e.c_str());
    } catch (const std::exception &e) XTP_FAIL("XTP service evidence: ",e)
    RESETSIGNAL
}

LOADFUNCS
ADDPROC(sessionlisten, "xtp.sessionlisten", "b", ".int", "peer = .string,services = .string,requireprotection = .int");
ADDPROC(sessionaccept, "xtp.sessionaccept", "b", ".int", "handle = .int,timeoutms = .int");
ADDPROC(sessionlistenerclose, "xtp.sessionlistenerclose", "b", ".int", "handle = .int");
ADDPROC(sessionopen, "xtp.sessionopen", "b", ".int", "peer = .string,service = .string,opentimeoutms = .int,protection = .string,keyprincipal = .string");
ADDPROC(sessionwrite, "xtp.sessionwrite", "b", ".int", "handle = .int,data = .binary,eom = .int,timeoutms = .int");
ADDPROC(sessionread, "xtp.sessionread", "b", ".binary", "handle = .int,maxbytes = .int,timeoutms = .int");
ADDPROC(sessionreadflag, "xtp.sessionreadflag", "b", ".string", "handle = .int");
ADDPROC(sessionshutdown, "xtp.sessionshutdown", "b", ".int", "handle = .int");
ADDPROC(sessionclose, "xtp.sessionclose", "b", ".int", "handle = .int,timeoutms = .int");
ADDPROC(sessionabort, "xtp.sessionabort", "b", ".int", "handle = .int");
ADDPROC(sessioninfo, "xtp.sessioninfo", "b", ".string", "handle = .int");
ADDPROC(sessionevidence, "xtp.sessionevidence", "b", ".string", "handle = .int");
ADDPROC(serviceevidence, "xtp.serviceevidence", "b", ".string", "peer = .string,service = .string,principal = .string,minimum = .string");
ENDLOADFUNCS
