 #include <memory>
int main(){ int* z = nullptr; double* d = nullptr; struct S {}; S* s = nullptr; void* v = nullptr; std::cout << z << d << s << v << (z == nullptr) << std::setw(4) << z << '|' << '\n'; std::shared_ptr<int> sp; std::unique_ptr<int> up; std::cout << sp << up.get() << sp.get() << '\n'; return 0; }
