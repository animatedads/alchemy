 template<bool B,class T,class U> struct C{using type=T;}; template<class T,class U> struct C<false,T,U>{using type=U;};
int main(){ C<true,int,std::string>::type a=3; typename C<false,int,std::string>::type b="x"; std::cout<<a<<b; return 0; }
