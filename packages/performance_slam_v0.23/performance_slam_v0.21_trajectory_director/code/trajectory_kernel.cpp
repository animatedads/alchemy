// Architecture: Tom Dyer | Coding: ChatGPT.
// Native quaternion path qualification provider. Uses the unchanged v0.18
// geometry test. Candidate trajectories are evaluated against future poses,
// rather than independently clamping and then applying a second collision fix.
#define main previous_collision_main
#include "collision_kernel.cpp"
#undef main
using Joints=array<int,4>;
using Angles=array<Q,4>;
using Vel=array<V,4>;
constexpr double DEG=180.0/3.14159265358979323846;
Q spherical(Q a,Q b,double t){
 double d=a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w;
 if(d<0){b={-b.x,-b.y,-b.z,-b.w};d=-d;}
 if(d>.9995)return blend(a,b,t);
 double an=acos(std::clamp(d,-1.0,1.0)),s=sin(an),x=sin((1-t)*an)/s,y=sin(t*an)/s;
 return norm({a.x*x+b.x*y,a.y*x+b.y*y,a.z*x+b.z*y,a.w*x+b.w*y});
}
// Relative rotation vector in the parent bone frame (degrees).
V turn(Q a,Q b){
 Q q=norm(mul(b,inv(a)));if(q.w<0)q={-q.x,-q.y,-q.z,-q.w};
 double l=sqrt(q.x*q.x+q.y*q.y+q.z*q.z);
 return l<1e-10?V{}:V{q.x,q.y,q.z}*(2*atan2(l,q.w)*DEG/l);
}
Angles getAngles(const Pose&p,const Joints&j){Angles a;for(int k=0;k<4;k++)a[k]=p.q[j[k]];return a;}
void apply(Pose&p,const Joints&j,const Angles&a){for(int k=0;k<4;k++)p.q[j[k]]=a[k];}
Angles mix(const Angles&a,const Angles&b,double t){Angles o;for(int i=0;i<4;i++)o[i]=spherical(a[i],b[i],t);return o;}
double angleError(const Angles&a,const Angles&b){double v=0;const double w[]={.7,1,.9,.35};for(int k=0;k<4;k++){double d=len(turn(a[k],b[k]));v+=w[k]*d*d;}return v;}
Angles average(const vector<Angles>&source,int center,int width){
 int lo=max(0,center-width),hi=min((int)source.size()-1,center+width);Angles a=source[lo];double total=0;
 for(int i=lo;i<=hi;i++){double u=double(i-center)/(width+.001),w=exp(-2.5*u*u);a=mix(a,source[i],w/(total+w));total+=w;}
 return a;
}
struct Candidate{Angles a;double cost=0;};
struct State{double cost=1e99;int prev=-1;Vel velocity{};};
struct Path{vector<Angles> a;double cost;};
Path solve(const Rig&r,const vector<Pose>&poses,int side,array<double,4> cap,int look){
 const auto&s=r.s[side];Joints j={r.b[s.arm].parent,s.arm,s.fore,s.hand};
 int n=poses.size();vector<Angles>base;for(auto&p:poses)base.push_back(getAngles(p,j));Angles bind;for(int k=0;k<4;k++)bind[k]=r.b[j[k]].bind;
 vector<vector<Candidate>>cs(n);
 for(int i=0;i<n;i++){
  Pose current=poses[i];const FK orig=r.fk(current);const V wrist=orig.p[s.hand],elbow=orig.p[s.fore];Angles smooth=average(base,i,look);
  auto add=[&](const Angles&a){
   for(auto&c:cs[i])if(angleError(a,c.a)<.015)return;
   Pose p=current;apply(p,j,a);auto f=r.fk(p);if(r.hit(f,side).count)return;
   double dev=angleError(a,base[i]),target=angleError(a,smooth);
   double we=len(f.p[s.hand]-wrist),ee=len(f.p[s.fore]-elbow);
   // Error against both original corrected gesture and the centered
   // look-ahead path. Wrist/elbow endpoint errors are in model cm.
   double cost=.008*dev+.010*target+.06*we*we+.025*ee*ee;
   cs[i].push_back({a,cost});
  };
  add(base[i]);add(smooth);
  // A candidate at the current timestamp is tested against the actual
  // current torso/head/fingers, even if generated from a neighboring target.
  for(int k=-look-2;k<=look+2;k++){
   int h=std::clamp(i+k,0,n-1);add(base[h]);add(mix(base[h],smooth,.5));
   if(k%2==0){for(int w:{2,4,look}){auto a=average(base,h,w);add(a);add(mix(a,base[i],.5));}}
  }
  for(double t:{.25,.5,.75})add(mix(base[i],smooth,t));
  // Do not infer a safe pose from its origin: even neutral candidates
  // must pass the collision guard under this frame's full body.
  add(bind);for(double x:{.25,.5,.75})add(mix(bind,smooth,x));
  if(cs[i].empty())throw runtime_error("no safe trajectory candidate at "+to_string(poses[i].t));
 }
 vector<vector<State>>dp(n);for(int i=0;i<n;i++)dp[i].resize(cs[i].size());
 for(size_t c=0;c<cs[0].size();c++)dp[0][c].cost=cs[0][c].cost;
 for(int i=1;i<n;i++){
  double dt=(poses[i].t-poses[i-1].t)/1000.;if(dt<=0)throw runtime_error("non-monotonic time");
  int reachable=0;
  for(size_t c=0;c<cs[i].size();c++){
   const auto&a=cs[i][c].a;State best;
   for(size_t p=0;p<cs[i-1].size();p++){
    const auto&prev=dp[i-1][p];if(prev.cost>=1e98)continue;
    Vel v;bool safe=true;double cost=prev.cost+cs[i][c].cost;
    for(int k=0;k<4;k++){
     v[k]=turn(cs[i-1][p].a[k],a[k])/dt;
     double speed=len(v[k]);if(speed>cap[k]+1e-7){safe=false;break;}
     cost+=.34*pow(speed/cap[k],2);
     if(i>1)cost+=3.2*pow(len(v[k]-prev.velocity[k])/cap[k],2);
    }
    if(safe&&cost<best.cost){best.cost=cost;best.prev=p;best.velocity=v;}
   }
   dp[i][c]=best;if(best.prev>=0)reachable++;
  }
  if(!reachable)throw runtime_error("no collision-safe rate-limited path at "+to_string(poses[i].t)+" side "+to_string(side));
 }
 int end=min_element(dp.back().begin(),dp.back().end(),[](auto&a,auto&b){return a.cost<b.cost;})-dp.back().begin();
 double cost=dp.back()[end].cost;vector<Angles>path(n);
 for(int i=n-1;i>=0;i--){path[i]=cs[i][end].a;end=dp[i][end].prev;}
 return{path,cost};
}
int main(int argc,char**argv){try{
 if(argc!=3)throw runtime_error("usage: trajectory_kernel INPUT OUTPUT");
 ifstream in(argv[1]);ofstream out(argv[2]);if(!in||!out)throw runtime_error("cannot open input/output");
 string magic;in>>magic;if(magic!="SLAMTRAJECTORY1")throw runtime_error("wrong format");
 array<double,4>cap;int look;in>>look;for(auto&v:cap)in>>v;if(look<1||look>30||*min_element(cap.begin(),cap.end())<=0)throw runtime_error("invalid settings");
 Rig r;int n;in>>n;if(n<1||n>200)throw runtime_error("bone count");r.b.resize(n);
 for(int i=0;i<n;i++){auto&b=r.b[i];in>>b.name>>b.parent>>b.local>>b.bind;if(b.parent>=i||b.parent< -1)throw runtime_error("bone order");r.ids[b.name]=i;}
 r.head=r.get("mixamorigHead");r.spine=r.get("mixamorigSpine2");Pose rest{};for(auto&b:r.b)rest.q.push_back(b.bind);r.bind=r.fk(rest,false);
 in>>r.upperR>>r.foreR>>r.palmR>>r.fingerR>>r.clear>>r.socket;int m;in>>m;for(int i=0;i<m;i++){Box b;string bn;in>>b.name>>bn>>b.lo>>b.hi;b.bone=r.get(bn);r.boxes.push_back(b);}
 for(int k=0;k<2;k++){auto&s=r.s[k];string pre="mixamorig"+string(k==0?"Left":"Right");s.sign=k==0?1:-1;s.arm=r.get(pre+"Arm");s.fore=r.get(pre+"ForeArm");s.hand=r.get(pre+"Hand");s.middle=r.get(pre+"HandMiddle1");for(string digit:{"Thumb","Index","Middle","Ring","Pinky"})for(int j=1;j<=3;j++)s.fingers.emplace_back(r.get(pre+"Hand"+digit+to_string(j)),r.get(pre+"Hand"+digit+to_string(j+1)));}
 int frames;in>>frames;if(frames<2||frames>1000000)throw runtime_error("frame count");vector<Pose>poses(frames);for(auto&p:poses){in>>p.t>>p.root>>p.head;p.q.resize(n);for(auto&q:p.q)in>>q;if(!in)throw runtime_error("truncated");}
 const auto L=solve(r,poses,0,cap,look),R=solve(r,poses,1,cap,look);cerr<<"Path objectives "<<L.cost<<" "<<R.cost<<"\n";
 out<<setprecision(12)<<"SLAMTRAJECTORYRESULT1 "<<frames<<"\n";
 int edits=0,pre=0;array<Angles,2>previous{};double maxRate[4]={};
 for(int i=0;i<frames;i++){
  Pose p=poses[i];FK old=r.fk(p);auto h0=r.hit(old,0),h1=r.hit(old,1);pre+=bool(h0.count||h1.count);
  Joints left={r.b[r.s[0].arm].parent,r.s[0].arm,r.s[0].fore,r.s[0].hand},right={r.b[r.s[1].arm].parent,r.s[1].arm,r.s[1].fore,r.s[1].hand};
  apply(p,left,L.a[i]);apply(p,right,R.a[i]);FK now=r.fk(p);auto a0=r.hit(now,0),a1=r.hit(now,1);if(a0.count||a1.count)throw runtime_error("final contact");
  double cl=len(now.p[r.s[0].hand]-old.p[r.s[0].hand]),cr=len(now.p[r.s[1].hand]-old.p[r.s[1].hand]);
  bool el=angleError(L.a[i],getAngles(poses[i],left))>1e-10,er=angleError(R.a[i],getAngles(poses[i],right))>1e-10;edits+=el||er;
  if(i){double dt=(p.t-poses[i-1].t)/1000.;for(int s=0;s<2;s++)for(int k=0;k<4;k++){double v=len(turn(previous[s][k],(s?R:L).a[i][k]))/dt;if(v>cap[k]+1e-7)throw runtime_error("final angular rate violation");maxRate[k]=max(v,maxRate[k]);}}
  previous={L.a[i],R.a[i]};
  out<<p.t<<' '<<h0.count<<' '<<h1.count<<" 0 0 "<<el<<' '<<er<<" 0 0 "<<cl<<' '<<cr<<' '<<h0.depth<<' '<<h1.depth<<' '<<h0.first<<' '<<h1.first<<'\n';
  for(auto&j:{left,right})for(int k:j)out<<r.b[k].name<<' '<<p.q[k]<<'\n';
 }
 out<<"SUMMARY "<<frames<<' '<<pre<<" 0 "<<edits<<" 0\n";
 cerr<<"Verified "<<frames<<" poses. Peak deg/sec clavicle arm elbow wrist: ";for(auto x:maxRate)cerr<<x<<' ';cerr<<'\n';
 return 0;
 }catch(const exception&e){cerr<<"trajectory_kernel: "<<e.what()<<'\n';return 1;}}
