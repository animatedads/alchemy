 template<class T> struct S{ std::vector<T> v; explicit S(std::vector<T> x):v(std::move(x)){} }; template<class T> S(std::vector<T>)->S<T>;
int main(){ S s(std::vector<int>{1,2}); std::cout<<s.v.size()<<s.v[0]; return 0; }
