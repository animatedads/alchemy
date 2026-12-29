 struct S{int n; S(int k):n(k){} friend void swap(S& a,S& b){ using std::swap; std::cout<<"u"; swap(a.n,b.n); }};
int main(){ S a{1},b{2}; swap(a,b); std::cout<<a.n<<b.n; return 0; }
