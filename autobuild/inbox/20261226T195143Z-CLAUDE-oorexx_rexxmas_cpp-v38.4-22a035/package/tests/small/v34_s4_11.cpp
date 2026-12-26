struct C{ double r; double area() const { return 3*r*r; } }; struct S{ double a; double area() const { return a*a; } };
int main(){ std::vector<std::variant<C,S>> v; v.push_back(C{2}); v.push_back(S{3}); double t=0; for(auto& x:v) t+=std::visit([](const auto& s){ return s.area(); },x); std::cout<<t; for(auto& x:v) std::cout<<x.index()<<std::holds_alternative<S>(x); return 0; }
