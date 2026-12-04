// Architecture: Tom Dyer. Coding: ChatGPT.
// Native geometry provider for ooRexx. No character-specific collision overrides.
// Units: model centimetres. Bone-local OBBs, finite segment/capsule test at
// each final display pose. Rigid lengths and finger local angles preserved.
#include <algorithm>
#include <array>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
constexpr double EPS=1e-10;
struct V {
 double x=0,y=0,z=0;
 double& operator[](int i){return i==0?x:i==1?y:z;}
 double operator[](int i) const{return i==0?x:i==1?y:z;}
 V operator+(V b)const{return{x+b.x,y+b.y,z+b.z};}
 V operator-(V b)const{return{x-b.x,y-b.y,z-b.z};}
 V operator*(double t)const{return{x*t,y*t,z*t};}
 V operator/(double t)const{return *this*(1/t);}
};
double dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
double len(V a){return sqrt(dot(a,a));}
V unit(V a,V fallback={1,0,0}){double n=len(a);return n<EPS?fallback:a/n;}
struct Q {double x=0,y=0,z=0,w=1;};
Q norm(Q q){double n=sqrt(q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w);if(!isfinite(n)||n<EPS)throw runtime_error("invalid quaternion");return{q.x/n,q.y/n,q.z/n,q.w/n};}
Q inv(Q q){return{-q.x,-q.y,-q.z,q.w};}
Q mul(Q a,Q b){return {a.w*b.x+a.x*b.w+a.y*b.z-a.z*b.y,a.w*b.y-a.x*b.z+a.y*b.w+a.z*b.x,a.w*b.z+a.x*b.y-a.y*b.x+a.z*b.w,a.w*b.w-a.x*b.x-a.y*b.y-a.z*b.z};}
V rot(Q q,V v){V u{q.x,q.y,q.z};V a=cross(u,v)*2;return v+a*q.w+cross(u,a);}
Q fromTo(V v,V u){v=unit(v);u=unit(u);double d=dot(v,u);if(d<-.999999){V a=unit(cross(v,abs(v.x)<.8?V{1,0,0}:V{0,1,0}));return{a.x,a.y,a.z,0};}V a=cross(v,u);return norm({a.x,a.y,a.z,1+d});}
Q blend(Q a,Q b,double t){double d=a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w;if(d<0)b={-b.x,-b.y,-b.z,-b.w};return norm({a.x*(1-t)+b.x*t,a.y*(1-t)+b.y*t,a.z*(1-t)+b.z*t,a.w*(1-t)+b.w*t});}
istream& operator>>(istream& s,V& v){return s>>v.x>>v.y>>v.z;}
istream& operator>>(istream& s,Q& q){s>>q.x>>q.y>>q.z>>q.w; q=norm(q);return s;}
ostream& operator<<(ostream& s,V v){return s<<v.x<<' '<<v.y<<' '<<v.z;}
ostream& operator<<(ostream& s,Q q){return s<<q.x<<' '<<q.y<<' '<<q.z<<' '<<q.w;}
struct Bone {string name;int parent;V local;Q bind;};
struct Box {string name;int bone;V lo,hi;};
struct FK {vector<V> p;vector<Q> q;};
struct Pose {int t;V root;Q head;vector<Q> q;};
struct Side {int arm,fore,hand,middle;vector<pair<int,int>> fingers;double sign;};
struct Hit {int count=0;double depth=0;string first="-";};
struct Rig{
 vector<Bone>b;vector<Box>boxes;map<string,int>ids;array<Side,2>s;
 int head,spine;double upperR,foreR,palmR,fingerR,clear,socket;
 FK bind;
 int get(const string& s)const{auto i=ids.find(s);if(i==ids.end())throw runtime_error("missing bone "+s);return i->second;}
 FK fk(const Pose& p,bool headOverride=true)const{
  FK f;f.p.resize(b.size());f.q.resize(b.size());
  for(size_t i=0;i<b.size();i++){int par=b[i].parent;if(par<0){f.p[i]=b[i].local+p.root;f.q[i]=p.q[i];}
   else{f.p[i]=f.p[par]+rot(f.q[par],b[i].local);f.q[i]=norm(mul(f.q[par],p.q[i]));}
   if((int)i==head && headOverride)f.q[i]=p.head;
  }return f;
 }
 static double dist2(V p,V lo,V hi){double d=0;for(int i=0;i<3;i++){double e=max({lo[i]-p[i],0.,p[i]-hi[i]});d+=e*e;}return d;}
 // Exact squared distance from finite segment to axis-aligned box:
 // cut at every face crossing, minimize each piecewise quadratic.
 static double segmentBox2(V a,V b,V lo,V hi){
  V d=b-a;vector<double> t{0,1};for(int i=0;i<3;i++)if(abs(d[i])>EPS)for(double k:{lo[i],hi[i]}){double x=(k-a[i])/d[i];if(x>0&&x<1)t.push_back(x);}
  sort(t.begin(),t.end());double best=numeric_limits<double>::infinity();
  for(size_t j=1;j<t.size();j++){double l=t[j-1],r=t[j],m=(l+r)*.5,A=0,B=0;
   for(int i=0;i<3;i++){double x=a[i]+d[i]*m;double e=0;if(x<lo[i])e=a[i]-lo[i];else if(x>hi[i])e=a[i]-hi[i];else continue;A+=d[i]*d[i];B+=e*d[i];}
   double u=A>EPS?clamp(-B/A,l,r):l;best=min({best,dist2(a+d*l,lo,hi),dist2(a+d*r,lo,hi),dist2(a+d*u,lo,hi)});
  }return best;
 }
 Hit hit(const FK& f,int side)const{
  const auto& s=this->s[side];Hit h;
  auto capsule=[&](V a,V b,double radius,const string& label){
   for(auto& box:boxes){auto q=norm(mul(bind.q[box.bone],inv(f.q[box.bone])));V la=bind.p[box.bone]+rot(q,a-f.p[box.bone]),lb=bind.p[box.bone]+rot(q,b-f.p[box.bone]);double rr=radius+clear;
    // cheap broad rejection (expanded bounds)
    bool reject=false;for(int i=0;i<3;i++)if(max(la[i],lb[i])<box.lo[i]-rr||min(la[i],lb[i])>box.hi[i]+rr){reject=true;break;}
    if(reject)continue;
    double d2=segmentBox2(la,lb,box.lo,box.hi);if(d2<rr*rr-1e-8){h.count++;h.depth=max(h.depth,rr-sqrt(max(0.,d2)));if(h.first=="-")h.first=label+":"+box.name;}
   }
  };
  V shoulder=f.p[s.arm],elbow=f.p[s.fore],wrist=f.p[s.hand];
  capsule(shoulder+(elbow-shoulder)*socket,elbow,upperR,"upper");
  capsule(elbow,wrist,foreR,"fore");
  capsule(wrist,f.p[s.middle],palmR,"palm");
  for(auto [a,b]:s.fingers)capsule(f.p[a],f.p[b],fingerR,"finger");
  return h;
 }
 // Rotation solve targeting exact shoulder-relative wrist while retaining
 // source elbow-plane orientation as the first pole candidate.
 Pose aim(const Pose& p,const FK& f,int side,V target,V pole,double holdWorld)const{
  Pose out=p;const Side& s=this->s[side];V shoulder=f.p[s.arm],axis=unit(target-shoulder);
  double l1=len(b[s.fore].local),l2=len(b[s.hand].local),d=clamp(len(target-shoulder),abs(l1-l2)+.05,l1+l2-.05);
  V along=axis*d;V pl=pole-axis*dot(pole,axis);if(len(pl)<.001){V spare=abs(axis.y)<.9?V{0,1,0}:V{1,0,0};pl=spare-axis*dot(spare,axis);}
  double at=(l1*l1-l2*l2+d*d)/(2*d),height=sqrt(max(0.,l1*l1-at*at));V e=axis*at+unit(pl)*height;
  Q qa=norm(mul(fromTo(rot(f.q[s.arm],b[s.fore].local),e),f.q[s.arm]));
  int pa=b[s.arm].parent;out.q[s.arm]=norm(mul(inv(f.q[pa]),qa));
  Q qf=norm(mul(qa,p.q[s.fore]));qf=norm(mul(fromTo(rot(qf,b[s.hand].local),along-e),qf));
  out.q[s.fore]=norm(mul(inv(qa),qf));
  Q desired=norm(mul(inv(qf),f.q[s.hand]));out.q[s.hand]=blend(p.q[s.hand],desired,holdWorld);return out;
 }
};
struct Correction {Pose p;Hit before,after;bool edited=false,fallback=false;V delta{},elbowDelta{};};
Correction correct(const Rig& r,const Pose& p,int side,V previous,V previousElbow){
 FK f=r.fk(p);const auto& s=r.s[side];Hit h=r.hit(f,side);Correction result{p,h,h,false,false,{}};
 V w=f.p[s.hand],e=f.p[s.fore],shoulder=f.p[s.arm];Q torso=norm(mul(f.q[r.spine],inv(r.bind.q[r.spine])));
 if(!h.count&&len(previous)<.25&&len(previousElbow)<.25)return result;
 // Retain a decaying safe offset after contact instead of instantly snapping back.
 V decayed=previous*.55;
 if(!h.count){for(double k:{1.,.5,.25}){auto test=r.aim(p,f,side,w+decayed*k,e-shoulder+previousElbow*.55*k,1);FK af=r.fk(test);Hit ah=r.hit(af,side);if(!ah.count){result.p=test;result.after=ah;result.edited=true;result.delta=af.p[s.hand]-w;result.elbowDelta=af.p[s.fore]-e;return result;}}return result;}
 const V outward=rot(torso,{s.sign,0,0}),front=rot(torso,{0,0,1}),up=rot(torso,{0,1,0});
 vector<V> dirs{front,outward,up,up*-1,front*-1,unit(front+outward),unit(front-outward),unit(front+up),unit(front-up),unit(outward+up),unit(outward-up),outward*-1,unit(outward+front+up),unit(outward+front-up)};
 vector<V> poles{e-shoulder,e-shoulder+previousElbow,outward,front,unit(outward+front),up*-1};
 V axis=unit(w-shoulder);V basePole=unit((e-shoulder)-axis*dot(e-shoulder,axis),outward);V perp=unit(cross(axis,basePole),front);
 vector<V> sameWristPoles;for(int k=1;k<=12;k++)for(double sign:{-1.,1.}){double a=k*3.141592653589793/12; sameWristPoles.push_back(basePole*cos(a)+perp*(sign*sin(a)));}
 double best=1e99;Pose bp=p;Hit bh=h;V bd{};bool found=false;
 auto tryPose=[&](const Pose& c,double penalty){
  FK cf=r.fk(c);Hit ch=r.hit(cf,side);if(ch.count)return;
  V delta=cf.p[s.hand]-w;double cost=len(delta)+.28*len(cf.p[s.fore]-e)+.28*len(delta-previous)+.20*len(cf.p[s.fore]-e-previousElbow)+penalty;
  if(cost<best){found=true;best=cost;bp=c;bh=ch;bd=delta;}
 };
 auto tryTarget=[&](V target){
  for(size_t i=0;i<poles.size();i++){auto c=r.aim(p,f,side,target,poles[i],1);tryPose(c,i==0?0:1.);
   if(!found||best>24){c=r.aim(p,f,side,target,poles[i],.55);tryPose(c,2.5+(i?1:0));}
  }
 };
 tryTarget(w);
 for(V pole:sameWristPoles)tryPose(r.aim(p,f,side,w,pole,1),.25);
 if(len(previous)>.2)tryTarget(w+previous);
 for(double d:{1.5,3.,5.,7.5,10.,14.,18.,24.,32.,45.,60.}){
  if(found&&d>best+4)break;
  for(V dir:dirs)tryTarget(w+dir*d);
 }
 if(!found){ // Anatomically reachable, outward bind-pose guard; all proxy
  // contacts are checked again, never silently accept a collision.
  Pose c=p;c.q[s.arm]=r.b[s.arm].bind;c.q[s.fore]=r.b[s.fore].bind;c.q[s.hand]=r.b[s.hand].bind;
  tryPose(c,12);if(found)result.fallback=true;
 }
 if(!found)throw runtime_error("No collision-free pose at "+to_string(p.t)+" "+(side==0?"left":"right")+" "+h.first);
 result.p=bp;result.after=bh;result.delta=bd;result.elbowDelta=r.fk(bp).p[s.fore]-e;result.edited=true;return result;
}
int main(int argc,char**argv){try{
 if(argc!=3)throw runtime_error("usage: collision_kernel INPUT OUTPUT");
 ifstream in(argv[1]);ofstream out(argv[2]);if(!in||!out)throw runtime_error("file open");string magic;in>>magic;if(magic!="SLAMCOLLISION1")throw runtime_error("input magic");
 Rig r;int n;in>>n;if(n<1||n>200)throw runtime_error("bone count");r.b.resize(n);
 for(int i=0;i<n;i++){auto&b=r.b[i];in>>b.name>>b.parent>>b.local>>b.bind;if(b.parent>=i||b.parent< -1)throw runtime_error("bone order");r.ids[b.name]=i;}
 r.head=r.get("mixamorigHead");r.spine=r.get("mixamorigSpine2");
 Pose rest{};for(auto& b:r.b)rest.q.push_back(b.bind);r.bind=r.fk(rest,false);
 in>>r.upperR>>r.foreR>>r.palmR>>r.fingerR>>r.clear>>r.socket;
 int m;in>>m;for(int i=0;i<m;i++){Box b;V worldLo,worldHi;string bn;in>>b.name>>bn>>worldLo>>worldHi;b.bone=r.get(bn);b.lo=worldLo;b.hi=worldHi;
  r.boxes.push_back(b);
 }
 for(int k=0;k<2;k++){Side& s=r.s[k];string pre="mixamorig"+string(k==0?"Left":"Right");s.sign=k==0?1:-1;s.arm=r.get(pre+"Arm");s.fore=r.get(pre+"ForeArm");s.hand=r.get(pre+"Hand");s.middle=r.get(pre+"HandMiddle1");
 for(const string digit:{"Thumb","Index","Middle","Ring","Pinky"})for(int j=1;j<=3;j++)s.fingers.emplace_back(r.get(pre+"Hand"+digit+to_string(j)),r.get(pre+"Hand"+digit+to_string(j+1)));}
 int frames;in>>frames;if(frames<1||frames>1000000)throw runtime_error("frame count");array<V,2> prev{},prevElbow{};int edits=0,preFrames=0,postFrames=0,fallback=0;out<<setprecision(12);
 out<<"SLAMCOLLISIONRESULT1 "<<frames<<"\n";
 for(int i=0;i<frames;i++){Pose p;in>>p.t>>p.root>>p.head;p.q.resize(n);for(auto&q:p.q)in>>q;if(!in)throw runtime_error("truncated poses");
  auto before=r.fk(p);auto h0=r.hit(before,0),h1=r.hit(before,1);preFrames+=(h0.count||h1.count);
  auto lc=correct(r,p,0,prev[0],prevElbow[0]);auto rc=correct(r,lc.p,1,prev[1],prevElbow[1]);auto final=r.fk(rc.p);auto k0=r.hit(final,0),k1=r.hit(final,1);
  if(k0.count||k1.count){postFrames++;throw runtime_error("final collision");}
  prev={lc.delta,rc.delta};prevElbow={lc.elbowDelta,rc.elbowDelta};edits+=(lc.edited||rc.edited);fallback+=lc.fallback+rc.fallback;
  out<<p.t<<' '<<h0.count<<' '<<h1.count<<' '<<k0.count<<' '<<k1.count<<' '<<lc.edited<<' '<<rc.edited<<' '<<lc.fallback<<' '<<rc.fallback<<' '<<len(lc.delta)<<' '<<len(rc.delta)<<' '<<h0.depth<<' '<<h1.depth<<' '<<h0.first<<' '<<h1.first<<"\n";
  for(auto&s:r.s)for(int j:{s.arm,s.fore,s.hand})out<<r.b[j].name<<' '<<rc.p.q[j]<<"\n";
 }
 out<<"SUMMARY "<<frames<<' '<<preFrames<<' '<<postFrames<<' '<<edits<<' '<<fallback<<"\n";
 cerr<<"Frames "<<frames<<", collision-before "<<preFrames<<", after "<<postFrames<<", edited "<<edits<<", fallback sides "<<fallback<<"\n";
 return 0;
 }catch(const exception&e){cerr<<"collision_kernel: "<<e.what()<<"\n";return 1;}}
