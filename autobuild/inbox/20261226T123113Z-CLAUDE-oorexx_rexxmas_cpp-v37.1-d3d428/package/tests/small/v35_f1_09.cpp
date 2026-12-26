 template<class T> struct P{}; template<> class P<int*>{public: int n=0; P& set(int k){n=k;return *this;}};
int main(){ P<int*> a; a.set(5); P<int*> b=a; b.set(6); std::cout<<a.n<<b.n; std::vector<P<int*>> v; v.push_back(a); std::cout<<v[0].n; return 0; }
