 struct S{int n; S(int k):n(k){}}; void swap(S& a,S& b){ std::cout<<"u"; std::swap(a.n,b.n); }
int main(){ S a{1},b{2}; swap(a,b); std::cout<<a.n<<b.n; return 0; }
