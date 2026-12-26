struct Del{ void operator()(int* p) const { std::cout<<"D"<<*p; delete p; } };
int main(){ { std::shared_ptr<int> p(new int(5),[](int* q){ std::cout<<"d"<<*q; delete q; }); auto q=p; } std::unique_ptr<int,Del> u(new int(7)); u.reset(new int(8)); std::cout<<*u; auto dl=[](int* p){ std::cout<<"L"; delete p; }; std::unique_ptr<int,decltype(dl)> w(new int(1),dl); return 0; }
