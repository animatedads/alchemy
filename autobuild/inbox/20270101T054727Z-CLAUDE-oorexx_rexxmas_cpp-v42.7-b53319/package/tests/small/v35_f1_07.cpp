 template<class T> struct P{static const int v=0;}; template<> struct P<std::vector<int>>{static const int v=1;}; template<> struct P<std::string>{static const int v=2;}; template<> struct P<std::pair<int,int>>{static const int v=3;};
int main(){ std::cout<<P<std::vector<int>>::v<<P<std::string>::v<<P<std::pair<int,int>>::v; return 0; }
