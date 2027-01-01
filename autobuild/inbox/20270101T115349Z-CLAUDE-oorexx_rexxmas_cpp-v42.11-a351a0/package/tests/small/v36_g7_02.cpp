 void f(std::string_view v){ for(char c:v) std::cout<<c; std::cout<<v.size()<<v<<v[0]<<v.substr(1); }
int main(){ const char* p="te"; f(p); f("ab"); f(std::string("cd")); char b[]="xy"; f(b); f(p+1); return 0; }
