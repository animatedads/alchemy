template<class T> struct C{ static inline int n=0; C(){ ++n; } };
int main(){ C<int> a,b; C<double> c; std::cout<<C<int>::n<<C<double>::n; return 0; }
