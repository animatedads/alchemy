 template<class T> struct R{using type=T;}; template<class T> struct R<T&>{using type=T;}; template<class T> struct R<T*>{typedef int type;};
int main(){ std::cout<<std::is_same<R<const char*>::type,int>::value<<std::is_same_v<R<int&>::type,int>; return 0; }
