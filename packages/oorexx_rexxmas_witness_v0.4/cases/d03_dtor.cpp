#include <iostream>
struct T{int n;T(int k):n(k){}~T(){std::cout<<"d"<<n;}};void f(){T a(1);T b(2);throw 5;}int main(){try{f();}catch(int e){std::cout<<"c"<<e;}{T c(3);}return 0;}
