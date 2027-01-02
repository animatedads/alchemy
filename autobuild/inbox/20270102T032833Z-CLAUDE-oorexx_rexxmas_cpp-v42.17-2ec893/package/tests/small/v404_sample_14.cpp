 struct Base { virtual void hello() { std::cout << "base "; } virtual ~Base() = default; }; struct Derived : Base { void hello() override { Base::hello(); std::cout << "derived "; } };
int main(){ Derived d; Base& r = d; r.hello(); std::cout << (dynamic_cast<Derived*>(&r) != nullptr) << typeid(r).name() << '\n'; return 0; }
