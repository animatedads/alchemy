struct L{ operator bool() const { return true; } }; int main(){ L x; if(x) std::cout<<"in"; if(!x) std::cout<<"no"; bool b=x; std::cout<<b; return 0; }
