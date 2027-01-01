 struct Base : std::exception { const char* what() const noexcept override { return "base"; } }; struct Derived : Base { int code = 7; const char* what() const noexcept override { return "derived"; } };
int main(){ try { throw Derived(); } catch (Base& b) { std::cout << b.what() << ' '; try { throw; } catch (Derived& d) { std::cout << d.what() << d.code; } } std::cout << '\n'; return 0; }
