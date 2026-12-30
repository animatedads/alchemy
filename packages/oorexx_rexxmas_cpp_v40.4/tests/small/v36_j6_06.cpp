 struct A{ int n=1; static A& get(){ static A a; return a; } static int count(){ static int c=0; return ++c; } };
int main(){ std::cout<<A::get().n; A::get().n=5; std::cout<<A::get().n<<A::count(); { static int k=0; ++k; std::cout<<k; } for(int i=0;i<3;++i){ static int k=10; std::cout<<k++; } return 0; }
