 struct A { int t; A(int x):t(x){} A(const A& o):t(o.t+1){} };
int main(){ A a=3; std::cout<<a.t; return 0; }
