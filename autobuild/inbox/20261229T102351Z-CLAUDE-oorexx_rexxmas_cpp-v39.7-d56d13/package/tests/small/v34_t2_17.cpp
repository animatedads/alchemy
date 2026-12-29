 struct S{int a,b;};
int main(){ S s{1,2},t; memcpy(&t,&s,sizeof s); t.a=7; std::cout<<s.a<<t.b; return 0; }
