struct C{ static inline int n=0; C(){ ++n; } };
int main(){ C a,b; std::cout<<C::n; return 0; }
