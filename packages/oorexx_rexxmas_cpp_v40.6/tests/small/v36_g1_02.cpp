 template<class T> struct Q{ T v; Q f() && { ++v; return std::move(*this); } }; template<class T> Q<T> mk(T x){ return Q<T>{x}; }
int main(){ std::cout<<mk(3).f().v; return 0; }
