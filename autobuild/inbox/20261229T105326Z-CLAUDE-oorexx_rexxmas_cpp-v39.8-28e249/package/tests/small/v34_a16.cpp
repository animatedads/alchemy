struct T{ int h,m; auto operator<=>(const T&) const=default; }; int main(){ T a{1,2},b{1,3}; std::cout<<(a<b)<<(a>b)<<(a==b)<<(a!=b)<<(a<=a); return 0; }
