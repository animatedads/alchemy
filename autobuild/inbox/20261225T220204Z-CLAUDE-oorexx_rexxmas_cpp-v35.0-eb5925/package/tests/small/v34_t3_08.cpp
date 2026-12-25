int main(){ auto s=[](const char* f,auto... a){ return sizeof...(a); }; std::cout<<s("x",1,2); return 0; }
