struct C{ static inline int n=0; int q=2; C(){ n+=q; } ~C(){ std::cout<<"d"<<--n; } };
int main(){ C a,b; std::cout<<C::n<<a.n; return 0; }
