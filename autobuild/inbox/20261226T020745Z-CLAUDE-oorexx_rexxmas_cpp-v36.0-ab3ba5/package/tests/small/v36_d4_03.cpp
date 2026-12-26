 struct B{ std::vector<int> a,b; const std::vector<int>& r; B(std::vector<int> x,const std::vector<int>& y):a(std::move(x)),b(y.begin(),y.end()),r(b){} };
int main(){ B b({1,2,3},{4,5}); std::cout<<b.a.size()<<b.b.size()<<b.r[0]; B c(b); std::cout<<c.a[2]; return 0; }
