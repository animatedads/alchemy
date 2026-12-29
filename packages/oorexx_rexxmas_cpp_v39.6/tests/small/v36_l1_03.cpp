 struct W{ int k; template<class T> operator T() const { return static_cast<T>(k); } std::string s(){ return "q"; } };
int main(){ W w{7}; int i=w; std::string s=w.s(); double d=w; std::cout<<i<<d; return 0; }
