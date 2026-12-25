struct L{ const char* n; L(const char* s):n(s){} operator bool() const { return true; } }; int main(){ if(L x{"i"}) std::cout<<x.n; for(L f("f");f;){ std::cout<<"body"; break; } return 0; }
