 
int main(){ const char* p="te"; std::string_view v=p; for(char c:v) std::cout<<c; std::cout<<v.size()<<v; return 0; }
