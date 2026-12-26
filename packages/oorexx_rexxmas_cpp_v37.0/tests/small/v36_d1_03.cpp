 int f(const std::string& s){ return s.size(); }
int main(){ char b[8]="ab"; std::string t(b); std::cout<<t.size(); std::cout<<f(b); t.append(b); std::cout<<t; return 0; }
