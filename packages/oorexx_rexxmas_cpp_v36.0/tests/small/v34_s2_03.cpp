template<class D> struct Cnt{ static int n; Cnt(){ ++n; } }; template<class D> int Cnt<D>::n=0; struct A:Cnt<A>{}; struct B:Cnt<B>{};
int main(){ A a,b; B c; std::cout<<A::n<<B::n<<a.n; return 0; }
