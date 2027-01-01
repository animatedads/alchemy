 void g(const char* s){ std::cout<<std::string(s).size(); }
int main(){ char b[8]="ab"; g(b); std::string q{b}; std::cout<<q; return 0; }
