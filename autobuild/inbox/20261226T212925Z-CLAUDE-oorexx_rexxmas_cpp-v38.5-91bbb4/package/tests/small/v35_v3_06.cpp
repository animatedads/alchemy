 template<std::size_t R,std::size_t C,class T=double> struct M{ std::array<T,R*C> a{}; M(std::initializer_list<std::initializer_list<T>> rows){ std::size_t i=0; for(const auto& r:rows) for(const T& x:r) a.at(i++)=x; } };
int main(){ M<1,2,int> m{{1,2}}; std::cout<<m.a[1]; M<2,2,int> f{{1,1},{1,0}}; std::cout<<f.a[3]<<f.a[1]; M<1,2> d{{0.5,1.25}}; std::cout<<d.a[1]; return 0; }
