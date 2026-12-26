 template<class T> struct P{int f(){return 0;}}; template<> struct P<int*>{int f(){return 1;}};
int main(){ P<int*> p; std::cout<<p.f()<<P<char*>().f(); return 0; }
