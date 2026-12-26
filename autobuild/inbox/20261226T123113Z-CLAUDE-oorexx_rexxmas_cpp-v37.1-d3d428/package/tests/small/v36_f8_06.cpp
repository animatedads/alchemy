 struct S{ int k; template<class T> S(T&&):k(1){} S(const S&):k(2){} S(S&&):k(3){} };
int main(){ S a(1); S b(a); const S c(2); S d(c); S e(std::move(a)); std::cout<<b.k<<d.k<<e.k; return 0; }
