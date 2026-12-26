 template<class T> struct P{int v=0;int f(){return 0;}}; template<> struct P<int*>{int v=1;int f(){return v+1;}}; struct Q:P<int*>{};
int main(){ std::cout<<Q().v<<Q().f(); return 0; }
