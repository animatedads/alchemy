 struct W{ int k; W()=default; W(int x):k(x){} };
int main(){ std::cout<<W().k; std::vector<W> v(1); std::cout<<v[0].k; return 0; }
