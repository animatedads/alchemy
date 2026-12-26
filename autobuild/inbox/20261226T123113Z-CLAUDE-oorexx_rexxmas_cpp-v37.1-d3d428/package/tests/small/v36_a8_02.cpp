 struct A{ int n=0; A& operator<<(std::pair<int,int> e){ n+=e.second; return *this; } };
int main(){ A a; a<<std::pair{1,2}<<std::make_pair(3,4); std::cout<<a.n; return 0; }
