template<class T> struct C{ static inline int n=0; int q; C(){ ++n; } };
int main(){ C<int> a,b; std::cout<<C<int>::n; return 0; }
