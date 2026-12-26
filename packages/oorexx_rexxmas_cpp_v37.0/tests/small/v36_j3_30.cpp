 constexpr int fib(int n){ return n<2?n:fib(n-1)+fib(n-2); } template<int N> constexpr long fact(){ if constexpr(N<=1) return 1; else return N*fact<N-1>(); } int gcd(int a,int b){ while(b){ int t=a%b; a=b; b=t; } return a; }
int main(){ std::cout<<fib(20)<<fact<5>()<<gcd(48,18); return 0; }
