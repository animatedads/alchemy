 void g(const char* s){ std::cout<<std::string(s).size(); }
int main(){ char b[8]="ab"; const char* p=b; std::cout<<p+1; char d[4]={'h','i'}; std::cout<<d<<std::string(d)<<std::strlen(d); std::string z; z=d; std::cout<<z.size(); std::ostringstream o; o<<b<<d; std::cout<<o.str(); g(b); std::string q{b}; std::cout<<q; std::cout<<std::string(b,1)<<std::string(b,b+2); return 0; }
