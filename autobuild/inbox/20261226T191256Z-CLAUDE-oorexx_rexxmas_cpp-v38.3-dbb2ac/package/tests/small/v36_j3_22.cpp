 
int main(){ std::istringstream in("3 4.5 abc x"); int i; double d; std::string s; char c; in>>i>>d>>s>>c; std::cout<<i<<d<<s<<c<<in.good()<<bool(in>>i)<<in.fail(); in.clear(); in.str("7"); in>>i; std::cout<<i<<in.eof(); return 0; }
