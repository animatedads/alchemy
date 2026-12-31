 const char* f(){ return __func__; } struct S{ std::string g(){ return __func__; } };
int main(){ std::cout<<(std::string(__func__)=="main")<<f()<<S().g(); return 0; }
