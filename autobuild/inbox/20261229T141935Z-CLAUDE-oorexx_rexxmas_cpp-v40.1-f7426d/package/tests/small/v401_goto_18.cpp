 struct T { int n; T(int x) : n(x) { std::cout << "c" << n << ' '; } ~T() { std::cout << "d" << n << ' '; } };
int main(){ T t(1); goto in; for (;;) { { T u(2); std::cout << "never "; } in: T w(3); std::cout << "x "; break; } std::cout << "| "; return 0; }
