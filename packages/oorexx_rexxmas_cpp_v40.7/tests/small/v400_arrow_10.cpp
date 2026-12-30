 #include <vector>
int main(){ struct P { int n; int get() const { return n; } }; P p{3}; P* q = &p; std::cout << q->get() << p.get() << '\n'; return 0; }
