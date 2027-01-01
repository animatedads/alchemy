 enum class Col{red,blue}; std::istream& operator>>(std::istream& is,Col& c){ std::string s; if(is>>s){ if(s=="red") c=Col::red; else if(s=="blue") c=Col::blue; else is.setstate(std::ios::failbit);} return is; }
int main(){ Col c; std::istringstream i("red blue pink"); while(i>>c) std::cout<<int(c); std::cout<<i.fail()<<i.bad(); return 0; }
