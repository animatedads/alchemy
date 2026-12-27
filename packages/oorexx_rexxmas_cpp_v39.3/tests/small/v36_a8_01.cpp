 using P=std::pair<std::string,int>; struct A{ int n=0; A& operator<<(std::pair<std::string,int> e){ n+=e.second; return *this; } };
int main(){ A a; a<<P(std::string("r"),2)<<P(std::string("p"),3); std::cout<<a.n; return 0; }
