 
int main(){ enum class E:char{A='x',B}; E e=E::B; std::cout<<static_cast<char>(e)<<(e>E::A); switch(e){ case E::A: std::cout<<1; case E::B: std::cout<<2; default: std::cout<<3; } enum O{P=1,Q=2,R=P|Q}; int z=R; std::cout<<z; return 0; }
