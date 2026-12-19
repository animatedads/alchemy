#include <oorexxapi.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
#include <atomic>
#include <cerrno>
#include <cstdlib>
#include <cctype>
#include <cstring>
#include <memory>
#include <mutex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

namespace {
struct Endpoint {
  int fd{-1};
  int family{AF_INET};
  sockaddr_storage destination{};
  socklen_t destinationLen{0};
  bool hasDestination{false};
  ~Endpoint(){ if(fd>=0) ::close(fd); }
};
std::atomic<uint64_t> nextHandle{1};
std::mutex tableLock;
std::unordered_map<uint64_t,std::shared_ptr<Endpoint>> endpoints;

void fail(RexxCallContext *c,const std::string&m){ c->RaiseException1(Rexx_Error_Incorrect_call_user_defined,c->NewStringFromAsciiz(m.c_str())); }
std::string err(const char *what){ return std::string(what)+": "+std::strerror(errno); }
std::shared_ptr<Endpoint> endpoint(uint64_t h){
  std::lock_guard<std::mutex> g(tableLock);
  auto i=endpoints.find(h);
  return i==endpoints.end() ? std::shared_ptr<Endpoint>{} : i->second;
}
uint32_t interfaceIndex(const char *iface){
  if(!iface || !*iface) return 0;
  bool numeric=true;
  for(const char *p=iface;*p;++p) if(!std::isdigit((unsigned char)*p)){ numeric=false; break; }
  if(numeric){
    unsigned long v=std::strtoul(iface,nullptr,10);
    if(v==0 || v>0xffffffffUL) throw std::runtime_error("invalid multicast interface index");
    return (uint32_t)v;
  }
  unsigned int i=if_nametoindex(iface);
  if(!i) throw std::runtime_error(err("if_nametoindex"));
  return i;
}
int familyFromName(const char *family){
  std::string f=family?family:"INET";
  for(char &c:f)c=(char)std::toupper((unsigned char)c);
  if(f=="INET" || f=="AF_INET" || f=="IPV4") return AF_INET;
  if(f=="INET6" || f=="AF_INET6" || f=="IPV6") return AF_INET6;
  throw std::runtime_error("unsupported multicast address family");
}
int familyFromAddress(const char *text){
  if(!text || !*text) throw std::runtime_error("empty IP address");
  in_addr a4{}; if(inet_pton(AF_INET,text,&a4)==1) return AF_INET;
  in6_addr a6{}; if(inet_pton(AF_INET6,text,&a6)==1) return AF_INET6;
  throw std::runtime_error("invalid IP address");
}
void ipSockaddr(const char *text,int family,uint32_t scopeId,sockaddr_storage &out){
  std::memset(&out,0,sizeof(out));
  if(family==AF_INET){
    auto *sin=reinterpret_cast<sockaddr_in*>(&out);
    sin->sin_family=AF_INET;
    if(!text || inet_pton(AF_INET,text,&sin->sin_addr)!=1) throw std::runtime_error("invalid IPv4 address");
    return;
  }
  if(family==AF_INET6){
    auto *sin6=reinterpret_cast<sockaddr_in6*>(&out);
    sin6->sin6_family=AF_INET6;
    sin6->sin6_scope_id=scopeId;
    if(!text || inet_pton(AF_INET6,text,&sin6->sin6_addr)!=1) throw std::runtime_error("invalid IPv6 address");
    return;
  }
  throw std::runtime_error("unsupported socket family");
}
std::vector<std::string> split(const char *csv){
  std::vector<std::string> out;
  if(!csv || !*csv) return out;
  std::stringstream ss(csv); std::string item;
  while(std::getline(ss,item,',')) if(!item.empty()) out.push_back(item);
  return out;
}
int protocolLevel(int family){ return family==AF_INET6 ? IPPROTO_IPV6 : IPPROTO_IP; }
int newUdp(int family,bool reuse,bool loopback,uint16_t bindPort,const char *iface){
  int fd=::socket(family,SOCK_DGRAM,IPPROTO_UDP);
  if(fd<0) throw std::runtime_error(err("socket"));
  int one=reuse?1:0;
  if(reuse && setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&one,sizeof(one))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("SO_REUSEADDR")); }
  if(family==AF_INET6){
    int v6only=1;
    if(setsockopt(fd,IPPROTO_IPV6,IPV6_V6ONLY,&v6only,sizeof(v6only))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("IPV6_V6ONLY")); }
    unsigned int loop=loopback?1U:0U;
    if(setsockopt(fd,IPPROTO_IPV6,IPV6_MULTICAST_LOOP,&loop,sizeof(loop))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("IPV6_MULTICAST_LOOP")); }
    if(iface && *iface){
      unsigned int idx=interfaceIndex(iface);
      if(setsockopt(fd,IPPROTO_IPV6,IPV6_MULTICAST_IF,&idx,sizeof(idx))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("IPV6_MULTICAST_IF")); }
    }
    if(bindPort){
      sockaddr_in6 local{}; local.sin6_family=AF_INET6; local.sin6_port=htons(bindPort); local.sin6_addr=in6addr_any;
      if(::bind(fd,reinterpret_cast<sockaddr*>(&local),sizeof(local))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("bind")); }
    }
  } else {
    unsigned char loop=loopback?1:0;
    if(setsockopt(fd,IPPROTO_IP,IP_MULTICAST_LOOP,&loop,sizeof(loop))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("IP_MULTICAST_LOOP")); }
    if(iface && *iface){
      ip_mreqn req{}; req.imr_ifindex=(int)interfaceIndex(iface);
      if(setsockopt(fd,IPPROTO_IP,IP_MULTICAST_IF,&req,sizeof(req))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("IP_MULTICAST_IF")); }
    }
    if(bindPort){
      sockaddr_in local{}; local.sin_family=AF_INET; local.sin_port=htons(bindPort); local.sin_addr.s_addr=htonl(INADDR_ANY);
      if(::bind(fd,reinterpret_cast<sockaddr*>(&local),sizeof(local))<0){ int e=errno;::close(fd);errno=e;throw std::runtime_error(err("bind")); }
    }
  }
  return fd;
}
uint64_t store(std::shared_ptr<Endpoint> p){ uint64_t h=nextHandle.fetch_add(1); std::lock_guard<std::mutex>g(tableLock); endpoints.emplace(h,std::move(p)); return h; }
int groupOp(const Endpoint &ep,int opt,const char *group,const char *iface){
  group_req req{}; req.gr_interface=interfaceIndex(iface); ipSockaddr(group,ep.family,req.gr_interface,req.gr_group);
  if(setsockopt(ep.fd,protocolLevel(ep.family),opt,&req,sizeof(req))<0) return -errno;
  return 0;
}
int sourceOp(const Endpoint &ep,int opt,const char *group,const char *source,const char *iface){
  group_source_req req{}; req.gsr_interface=interfaceIndex(iface);
  ipSockaddr(group,ep.family,req.gsr_interface,req.gsr_group);
  ipSockaddr(source,ep.family,0,req.gsr_source);
  if(setsockopt(ep.fd,protocolLevel(ep.family),opt,&req,sizeof(req))<0) return -errno;
  return 0;
}
int setFilter(const Endpoint &ep,const char *group,const char *iface,const char *mode,const char *csv){
  auto sources=split(csv);
  const size_t bytes=GROUP_FILTER_SIZE(sources.size());
  std::vector<unsigned char> storage(bytes);
  auto *f=reinterpret_cast<group_filter*>(storage.data());
  std::memset(f,0,bytes);
  f->gf_interface=interfaceIndex(iface); ipSockaddr(group,ep.family,f->gf_interface,f->gf_group);
  std::string m=mode?mode:""; for(char &c:m)c=(char)std::toupper((unsigned char)c);
  if(m=="INCLUDE") f->gf_fmode=MCAST_INCLUDE;
  else if(m=="EXCLUDE") f->gf_fmode=MCAST_EXCLUDE;
  else return -EINVAL;
  f->gf_numsrc=(uint32_t)sources.size();
  for(size_t i=0;i<sources.size();++i) ipSockaddr(sources[i].c_str(),ep.family,0,f->gf_slist[i]);
  if(setsockopt(ep.fd,protocolLevel(ep.family),MCAST_MSFILTER,f,(socklen_t)bytes)<0) return -errno;
  return 0;
}
std::string sockaddrText(const sockaddr_storage &ss,int family){
  char buf[INET6_ADDRSTRLEN]{};
  if(family==AF_INET){ auto *sin=reinterpret_cast<const sockaddr_in*>(&ss); return inet_ntop(AF_INET,&sin->sin_addr,buf,sizeof(buf))?buf:"?"; }
  auto *sin6=reinterpret_cast<const sockaddr_in6*>(&ss); return inet_ntop(AF_INET6,&sin6->sin6_addr,buf,sizeof(buf))?buf:"?";
}
std::string getFilter(const Endpoint &ep,const char *group,const char *iface){
  constexpr size_t cap=64;
  std::vector<unsigned char> storage(GROUP_FILTER_SIZE(cap));
  auto *f=reinterpret_cast<group_filter*>(storage.data());
  std::memset(f,0,storage.size()); f->gf_interface=interfaceIndex(iface); ipSockaddr(group,ep.family,f->gf_interface,f->gf_group); f->gf_numsrc=cap;
  socklen_t len=(socklen_t)storage.size();
  if(getsockopt(ep.fd,protocolLevel(ep.family),MCAST_MSFILTER,f,&len)<0) throw std::runtime_error(err("MCAST_MSFILTER get"));
  std::ostringstream out; out<<(f->gf_fmode==MCAST_INCLUDE?"INCLUDE":"EXCLUDE")<<"|";
  for(uint32_t i=0;i<f->gf_numsrc && i<cap;++i){ if(i) out << ","; out << sockaddrText(f->gf_slist[i],ep.family); }
  return out.str();
}
void configureDestination(Endpoint &ep,const char *group,uint16_t port,const char *iface){
  const uint32_t idx=interfaceIndex(iface);
  ipSockaddr(group,ep.family,idx,ep.destination);
  if(ep.family==AF_INET){
    auto *sin=reinterpret_cast<sockaddr_in*>(&ep.destination); sin->sin_port=htons(port);
    if(!IN_MULTICAST(ntohl(sin->sin_addr.s_addr))) throw std::runtime_error("destination is not IPv4 multicast");
    ep.destinationLen=sizeof(sockaddr_in);
  } else {
    auto *sin6=reinterpret_cast<sockaddr_in6*>(&ep.destination); sin6->sin6_port=htons(port);
    if(!IN6_IS_ADDR_MULTICAST(&sin6->sin6_addr)) throw std::runtime_error("destination is not IPv6 multicast");
    ep.destinationLen=sizeof(sockaddr_in6);
  }
  ep.hasDestination=true;
}
}

RexxRoutine0(RexxStringObject,ipmNativeVersion){ return context->NewStringFromAsciiz("linux-rfc3678-ipv4-ipv6-v2"); }
RexxRoutine5(uint64_t,ipmNativeSenderOpen,CSTRING,group,uint16_t,port,CSTRING,iface,int,ttl,int,loopback){
  try{
    auto p=std::make_shared<Endpoint>(); p->family=familyFromAddress(group); p->fd=newUdp(p->family,false,loopback!=0,0,iface);
    if(ttl<0 || ttl>255) throw std::runtime_error("multicast hop limit out of range");
    if(p->family==AF_INET6){ int hops=ttl; if(setsockopt(p->fd,IPPROTO_IPV6,IPV6_MULTICAST_HOPS,&hops,sizeof(hops))<0) throw std::runtime_error(err("IPV6_MULTICAST_HOPS")); }
    else { unsigned char t=(unsigned char)ttl; if(setsockopt(p->fd,IPPROTO_IP,IP_MULTICAST_TTL,&t,sizeof(t))<0) throw std::runtime_error(err("IP_MULTICAST_TTL")); }
    configureDestination(*p,group,port,iface);
    return store(std::move(p));
  }catch(const std::exception&e){ fail(context,std::string("multicast sender open: ")+e.what()); return 0; }
}
RexxRoutine7(uint64_t,ipmNativeListenerOpen,CSTRING,group,uint16_t,port,CSTRING,iface,CSTRING,mode,CSTRING,sources,int,loopback,int,reuse){
  try{
    auto p=std::make_shared<Endpoint>(); p->family=familyFromAddress(group); p->fd=newUdp(p->family,reuse!=0,loopback!=0,port,iface);
    std::string m=mode?mode:"ANY"; for(char &c:m)c=(char)std::toupper((unsigned char)c);
    int rc=0;
    if(m=="ANY") rc=groupOp(*p,MCAST_JOIN_GROUP,group,iface);
    else if(m=="INCLUDE"){
      auto list=split(sources); if(list.empty()) throw std::runtime_error("INCLUDE filter requires sources");
      for(const auto&s:list){ rc=sourceOp(*p,MCAST_JOIN_SOURCE_GROUP,group,s.c_str(),iface); if(rc)break; }
    } else if(m=="EXCLUDE"){
      rc=groupOp(*p,MCAST_JOIN_GROUP,group,iface); if(!rc) rc=setFilter(*p,group,iface,"EXCLUDE",sources);
    } else throw std::runtime_error("unknown multicast filter mode");
    if(rc) throw std::runtime_error(std::string("multicast membership failed errno=")+std::to_string(-rc));
    return store(std::move(p));
  }catch(const std::exception&e){ fail(context,std::string("multicast listener open: ")+e.what()); return 0; }
}
RexxRoutine4(uint64_t,ipmNativeMembershipOpen,uint16_t,port,CSTRING,iface,int,loopback,int,reuse){
  try{ auto p=std::make_shared<Endpoint>(); p->family=AF_INET; p->fd=newUdp(AF_INET,reuse!=0,loopback!=0,port,iface); return store(std::move(p)); }
  catch(const std::exception&e){ fail(context,std::string("membership socket open: ")+e.what()); return 0; }
}
RexxRoutine5(uint64_t,ipmNativeMembershipOpenFamily,CSTRING,family,uint16_t,port,CSTRING,iface,int,loopback,int,reuse){
  try{ auto p=std::make_shared<Endpoint>(); p->family=familyFromName(family); p->fd=newUdp(p->family,reuse!=0,loopback!=0,port,iface); return store(std::move(p)); }
  catch(const std::exception&e){ fail(context,std::string("membership socket open: ")+e.what()); return 0; }
}
RexxRoutine2(int,ipmNativeSenderSend,uint64_t,handle,RexxStringObject,bytes){
  try{ auto p=endpoint(handle); if(!p||!p->hasDestination)throw std::runtime_error("unknown sender handle"); size_t n=context->StringLength(bytes); ssize_t rc=sendto(p->fd,context->StringData(bytes),n,0,reinterpret_cast<sockaddr*>(&p->destination),p->destinationLen); if(rc<0)throw std::runtime_error(err("sendto")); return (int)rc; }
  catch(const std::exception&e){ fail(context,std::string("multicast send: ")+e.what()); return -1; }
}
RexxRoutine1(RexxObjectPtr,ipmNativeReceive,uint64_t,handle){
  try{ auto p=endpoint(handle); if(!p)throw std::runtime_error("unknown listener handle"); std::vector<char> buf(65536); ssize_t n=recvfrom(p->fd,buf.data(),buf.size(),0,nullptr,nullptr); if(n<0)throw std::runtime_error(err("recvfrom")); return context->NewString(buf.data(),(size_t)n); }
  catch(const std::exception&e){ fail(context,std::string("multicast receive: ")+e.what()); return NULLOBJECT; }
}
RexxRoutine1(int,ipmNativeDescriptor,uint64_t,handle){ (void)context; auto p=endpoint(handle); return p?p->fd:-1; }
RexxRoutine3(int,ipmNativeJoinGroup,uint64_t,h,CSTRING,g,CSTRING,i){ (void)context; auto p=endpoint(h); return p?groupOp(*p,MCAST_JOIN_GROUP,g,i):-EBADF; }
RexxRoutine3(int,ipmNativeLeaveGroup,uint64_t,h,CSTRING,g,CSTRING,i){ (void)context; auto p=endpoint(h); return p?groupOp(*p,MCAST_LEAVE_GROUP,g,i):-EBADF; }
RexxRoutine4(int,ipmNativeJoinSourceGroup,uint64_t,h,CSTRING,g,CSTRING,s,CSTRING,i){ (void)context; auto p=endpoint(h); return p?sourceOp(*p,MCAST_JOIN_SOURCE_GROUP,g,s,i):-EBADF; }
RexxRoutine4(int,ipmNativeLeaveSourceGroup,uint64_t,h,CSTRING,g,CSTRING,s,CSTRING,i){ (void)context; auto p=endpoint(h); return p?sourceOp(*p,MCAST_LEAVE_SOURCE_GROUP,g,s,i):-EBADF; }
RexxRoutine5(int,ipmNativeSetFilter,uint64_t,h,CSTRING,g,CSTRING,i,CSTRING,m,CSTRING,s){ (void)context; auto p=endpoint(h); return p?setFilter(*p,g,i,m,s):-EBADF; }
RexxRoutine3(RexxStringObject,ipmNativeGetFilter,uint64_t,h,CSTRING,g,CSTRING,i){
  try{ auto p=endpoint(h); if(!p)throw std::runtime_error("unknown membership handle"); std::string v=getFilter(*p,g,i); return context->NewStringFromAsciiz(v.c_str()); }
  catch(const std::exception&e){ fail(context,std::string("get multicast filter: ")+e.what()); return NULLOBJECT; }
}
RexxRoutine1(int,ipmNativeClose,uint64_t,h){
  (void)context;
  std::lock_guard<std::mutex> g(tableLock);
  endpoints.erase(h);
  return 0;
}

RexxRoutineEntry routines[]={
 REXX_TYPED_ROUTINE(ipmNativeVersion,ipmNativeVersion),
 REXX_TYPED_ROUTINE(ipmNativeSenderOpen,ipmNativeSenderOpen),REXX_TYPED_ROUTINE(ipmNativeListenerOpen,ipmNativeListenerOpen),REXX_TYPED_ROUTINE(ipmNativeMembershipOpen,ipmNativeMembershipOpen),REXX_TYPED_ROUTINE(ipmNativeMembershipOpenFamily,ipmNativeMembershipOpenFamily),
 REXX_TYPED_ROUTINE(ipmNativeSenderSend,ipmNativeSenderSend),REXX_TYPED_ROUTINE(ipmNativeReceive,ipmNativeReceive),REXX_TYPED_ROUTINE(ipmNativeDescriptor,ipmNativeDescriptor),
 REXX_TYPED_ROUTINE(ipmNativeJoinGroup,ipmNativeJoinGroup),REXX_TYPED_ROUTINE(ipmNativeLeaveGroup,ipmNativeLeaveGroup),REXX_TYPED_ROUTINE(ipmNativeJoinSourceGroup,ipmNativeJoinSourceGroup),REXX_TYPED_ROUTINE(ipmNativeLeaveSourceGroup,ipmNativeLeaveSourceGroup),
 REXX_TYPED_ROUTINE(ipmNativeSetFilter,ipmNativeSetFilter),REXX_TYPED_ROUTINE(ipmNativeGetFilter,ipmNativeGetFilter),REXX_TYPED_ROUTINE(ipmNativeClose,ipmNativeClose),REXX_LAST_ROUTINE()};
RexxPackageEntry oorexx_ip_multicast_native_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"oorexx_ip_multicast_native","0.1-dev2",nullptr,nullptr,routines,nullptr};
OOREXX_GET_PACKAGE(oorexx_ip_multicast_native);
