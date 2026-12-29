 template<class T> struct P{T t; P(T a):t(a){} T get(){return t;}}; template<> struct P<int*>{int* t; P(int* a):t(a){} ~P(){std::cout<<"~";} int get(){return *t;}};
int main(){ int x=4; P<int*> p(&x); std::cout<<p.get(); P<int> q(3); std::cout<<q.get(); return 0; }
