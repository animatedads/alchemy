#include <iostream>
struct T{int n;T(int k){n=k;}~T(){std::cout<<"d"<<n;}};int main(){T a(1);T b(2);return 0;}
