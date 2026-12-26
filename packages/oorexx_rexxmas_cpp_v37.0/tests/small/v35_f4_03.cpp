 struct S{ struct{int a,b;} in; struct{int x; int y;}; };
int main(){ S s; s.in.a=1; s.in.b=2; s.x=3; std::cout<<s.in.a+s.in.b+s.x; return 0; }
