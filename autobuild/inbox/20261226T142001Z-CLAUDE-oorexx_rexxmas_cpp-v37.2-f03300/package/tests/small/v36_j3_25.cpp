 struct T{ int k; T(int x):k(x){} ~T(){ std::cout<<'~'<<k; } };
int main(){ auto p=std::make_shared<T>(1); std::weak_ptr<T> w=p; { auto q=p; std::cout<<p.use_count(); } std::cout<<w.use_count()<<w.expired(); p=std::make_shared<T>(2); std::cout<<w.expired(); T* r=new T(3); std::unique_ptr<T> u(r); u.reset(new T(4)); std::cout<<u->k; return 0; }
