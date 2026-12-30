 struct B { virtual ~B() {} virtual char name() const { return 'b'; } }; struct D : B { char name() const override { return 'd'; } };
int main(){ std::vector<B*> v{new D}; std::vector<D> d(1); auto it = d.begin(); std::cout << (*v.begin())->name() << it->name() << it->B::name() << '\n'; delete v[0]; return 0; }
