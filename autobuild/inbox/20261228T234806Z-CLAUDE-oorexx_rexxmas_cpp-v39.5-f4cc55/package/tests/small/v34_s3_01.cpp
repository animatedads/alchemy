template<class T> struct C{ static inline int n=0; C(){ ++n; } };
int main(){ C<int> a; C<int> b; std::cout<<C<int>::n; return 0; }
