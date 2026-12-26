 template<class T> struct P{static constexpr int v=0;}; template<> struct P<int*>{static constexpr int v=1;}; template<class T> int g(){return P<T>::v;}
int main(){ std::cout<<g<int>()<<g<int*>(); return 0; }
