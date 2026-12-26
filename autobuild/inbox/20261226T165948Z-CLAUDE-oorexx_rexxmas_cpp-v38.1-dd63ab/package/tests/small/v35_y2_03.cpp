 struct It{int operator*()const{return 3;} It& operator++(){return *this;}}; struct R{It begin()const{return {};}}; template<class X> auto g(const X& x){ std::vector<std::decay_t<decltype(*x.begin())>> v; v.push_back(*x.begin()); return v[0]; }
int main(){ It i; using T=std::decay_t<decltype(*i)>; T t=4; std::cout<<t<<g(R{}); return 0; }
