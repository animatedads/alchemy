 template<class T> struct P{int f(){return 0;}}; template<class T> struct P<T*>{int f(){return 1;}}; template<class T> struct P<std::vector<T>>{int f(){return 2+P<T>().f();}};
int main(){ P<int*> p; std::cout<<p.f()<<P<int>().f()<<P<std::vector<int>>().f(); return 0; }
