 struct Out { static inline int n=0; template<class T> struct Box { T v; int twice() const { ++n; return 2*v; } }; static Box<int> make(int x){ ++n; return Box<int>{x}; } };
int main(){ Out::Box<int> b{4}; std::cout<<b.twice()<<Out::make(5).v<<Out::n; Out::Box<std::string> s{"q"}; std::cout<<s.v; return 0; }
