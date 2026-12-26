struct S{ char c; double d; float f; unsigned u; bool b; short s; };
int main(){ S s; s.c=65; s.d=1; s.f=0.1; s.u=-1; s.b=7; s.s=70000; std::cout<<s.c<<s.d/2<<(s.f==0.1)<<s.u<<s.b<<s.s; S t{66,3,2.5,1,0,5}; std::cout<<t.c<<t.d/2<<t.f; t.d=t.c; std::cout<<t.d; S* p=&t; p->s+=32767; std::cout<<p->s; std::cout<<sizeof(S); return 0; }
