 class C{ struct Cmd{ virtual ~Cmd()=default; virtual void redo(std::string&)=0; }; struct Ins final:Cmd{ int at; Ins(int a):at(a){} void redo(std::string& d)override{d+="x";} }; std::unique_ptr<Cmd> p; public: void f(){ p=std::make_unique<Ins>(3); std::string s; p->redo(s); std::cout<<s; } };
int main(){ C c; c.f(); std::cout<<sizeof(c); return 0; }
