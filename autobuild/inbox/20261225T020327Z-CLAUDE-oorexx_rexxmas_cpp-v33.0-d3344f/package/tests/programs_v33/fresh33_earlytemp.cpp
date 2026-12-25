#include <iostream>
#include <string>
struct L{ const char* n; L(const char* s):n(s){ std::cout<<"["<<n; } ~L(){ std::cout<<n<<"]"; } bool ok() const { return true; } operator bool() const { return true; } };
L get(const char* s){ return L(s); }
int main(){ if(get("a").ok()&&get("b").ok()) std::cout<<"."; while(get("w").ok()){ std::cout<<"!"; break; } switch(int(get("s").ok())){ case 1: std::cout<<"one"; } if(L x{"i"}) std::cout<<"in"; for(L f("f");f.ok();){ std::cout<<"body"; break; } (void)get("v"); const L& r=get("r"); std::cout<<" end\n"; return 0; }
