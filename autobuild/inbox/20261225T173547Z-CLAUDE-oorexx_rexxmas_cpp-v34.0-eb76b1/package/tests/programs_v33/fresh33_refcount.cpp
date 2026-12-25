#include <iostream>
class Ref{ struct Box{ int v; int n; }; Box* b; void drop(){ if(--b->n==0){ std::cout<<"del"<<b->v<<" "; delete b; } } public: Ref(int v):b(new Box{v,1}){} Ref(const Ref& o):b(o.b){ b->n++; } Ref& operator=(const Ref& o){ if(b!=o.b){ drop(); b=o.b; b->n++; } return *this; } ~Ref(){ drop(); } int uses() const { return b->n; } int get() const { return b->v; } };
Ref same(Ref r){ return r; }
int main(){ Ref a(1); { Ref b=a; Ref c(2); std::cout<<a.uses()<<c.uses()<<" "; c=b; std::cout<<a.uses()<<" "; } std::cout<<a.uses()<<" "<<same(a).uses()<<" "<<a.uses()<<" "; a=Ref(5); std::cout<<a.get()<<"\n"; return 0; }
