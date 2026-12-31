int main(){ std::stringstream s; s<<1<<" "<<2; int a; s>>a; std::cout<<s.str(); s.str(""); s.clear(); s<<"q r"; std::string x; while(s>>x) std::cout<<x<<",";std::cout<<s.eof()<<s.fail(); return 0; }
