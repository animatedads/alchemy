// Deterministic artificial acoustic patterns. NOT speech or recordings of people.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <map>
#include <array>
#include <vector>
#include <string>
#include <random>
#include <stdexcept>

constexpr double PI=3.14159265358979323846;
const std::map<std::string,std::vector<std::string>> lex={
 {"alpha",{"AA","IY"}},{"bravo",{"IY","UW"}},{"charlie",{"UW","AA"}},{"delta",{"AA","UW"}}
};
const std::map<std::string,std::array<double,3>> bands={
 {"AA",{650,1250,2450}},{"IY",{320,2300,3000}},{"UW",{400,850,1850}}
};
struct Example {std::string id,sp,split; double shift; std::vector<std::string> words;};
int main(int argc,char**argv){
 if(argc!=2 && argc!=3) return 2;
 const bool routing=argc==3 && std::string(argv[2])=="routing";
 if(argc==3&&!routing) return 2;
 const std::string dir=argv[1]; std::ofstream ix(dir+"/index.tsv");
 if(!ix) return 2;
 ix<<"segment_id\tspeaker_id\tsplit\tduration_ms\ttext\n";
 {
  std::ofstream l(dir+"/lexicon.tsv");
  l<<"word\tphones\n";
  for(const auto& x:lex){l<<x.first<<"\t"; for(size_t i=0;i<x.second.size();++i)l<<(i?" ":"")<<x.second[i];l<<"\n";}
 }
 std::vector<Example> examples={
 {"tr01","ref-A","train",1.00,{"alpha","bravo","charlie"}},
 {"tr02","ref-A","train",1.01,{"delta","charlie","alpha"}},
 {"tr03","ref-A","train",0.99,{"bravo","delta","alpha"}},
 {"tr04","ref-B","train",1.22,{"alpha","bravo","charlie"}},
 {"tr05","ref-B","train",1.21,{"delta","charlie","alpha"}},
 {"tr06","ref-B","train",1.23,{"bravo","delta","alpha"}},
 {"te01","ref-A","test",1.005,{"charlie","delta","bravo"}},
 {"te02","ref-B","test",1.215,{"bravo","alpha","delta"}},
 {"te03","unseen-C","test",1.03,{"delta","alpha","charlie"}},
 {"te04","unseen-D","test",1.19,{"charlie","bravo","alpha"}},
 {"te05","unseen-C","test",1.035,{"alpha","alpha","bravo"}},
 {"te06","unseen-D","test",1.185,{"delta","delta","charlie"}}
 };
 // Independent synthetic routing cohort. Development and test unseen
 // keys differ, with no reuse of the earlier regression recordings.
 if(routing){
    examples={
     {"rt01","ref-A","train",1.00,{"alpha","bravo","charlie"}},
     {"rt02","ref-A","train",1.01,{"delta","charlie","alpha"}},
     {"rt03","ref-A","train",0.99,{"bravo","delta","alpha"}},
     {"rt04","ref-B","train",1.22,{"alpha","bravo","charlie"}},
     {"rt05","ref-B","train",1.21,{"delta","charlie","alpha"}},
     {"rt06","ref-B","train",1.23,{"bravo","delta","alpha"}},
     {"dv01","dev-A","dev",1.025,{"charlie","alpha","bravo"}},
     {"dv02","dev-B","dev",1.195,{"bravo","charlie","delta"}},
     {"dv03","dev-A","dev",0.975,{"delta","alpha","alpha"}},
     {"dv04","dev-B","dev",1.245,{"charlie","delta","bravo"}},
     {"dv05","dev-OOD","dev",1.65,{"alpha","bravo","delta"}},
     {"dv06","dev-OOD","dev",1.72,{"bravo","delta","charlie"}},
     {"ht01","ref-A","test",1.007,{"bravo","delta","charlie"}},
     {"ht02","ref-B","test",1.217,{"alpha","alpha","delta"}},
     {"ht03","test-C","test",1.018,{"delta","charlie","bravo"}},
     {"ht04","test-D","test",1.202,{"charlie","alpha","delta"}},
     {"ht05","test-C","test",0.982,{"bravo","alpha","charlie"}},
     {"ht06","test-D","test",1.238,{"delta","delta","alpha"}},
     {"ht07","test-OOD","test",1.68,{"charlie","bravo","delta"}},
     {"ht08","test-OOD","test",1.75,{"bravo","delta","alpha"}}
    };
 }
 unsigned seed=routing?92000:1040;
 for(const auto& ex:examples){
  std::mt19937 rng(seed++);
  auto random=[&](){return static_cast<double>(rng())/4294967295.0;};
  std::ofstream pcm(dir+"/"+ex.id+".pcm",std::ios::binary);
  std::ofstream ph(dir+"/"+ex.id+".phones.tsv");
  if(!pcm||!ph) return 2;
  ph<<"phone\tstart_ms\tend_ms\n";
  int t=0;
  std::string text;
  for(const auto& word:ex.words){
   if(!text.empty()) text+=' ';
   text+=word;
   for(const auto& p:lex.at(word)){
    auto f=bands.at(p); int dur=150+static_cast<int>(random()*45);
    const int ns=dur*16;
    std::array<double,3> phase={2*PI*random(),2*PI*random(),2*PI*random()};
    const double shift=ex.shift*(0.995+0.01*random());
    ph<<p<<"\t"<<t<<"\t"<<t+dur<<"\n";
    for(int j=0;j<ns;++j){
     double sec=j/16000.0;
     double env=std::min({1.0,j/80.0,(ns-1-j)/80.0});
     double x=0;
     const std::array<double,3> amp={0.45,0.26,0.14};
     for(size_t k=0;k<3;++k) x+=amp[k]*std::sin(2*PI*f[k]*shift*sec+phase[k]);
     x=env*(x*0.65 + 0.018*(2*random()-1));
     auto u=static_cast<uint16_t>(static_cast<int16_t>(std::round(x*32767)));
     pcm.put(static_cast<char>(u&255));pcm.put(static_cast<char>(u>>8));
    }
    t+=dur;
   }
  }
  ix<<ex.id<<"\t"<<ex.sp<<"\t"<<ex.split<<"\t"<<t<<"\t"<<text<<"\n";
 }
 return ix?0:2;
}
