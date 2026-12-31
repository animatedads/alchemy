 template<class T> struct P{using type=T;}; template<> struct P<int*>{using type=double;};
int main(){ std::cout<<std::is_same_v<P<char>::type,char>; return 0; }
