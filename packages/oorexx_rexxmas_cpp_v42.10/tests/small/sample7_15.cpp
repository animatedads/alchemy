 struct V { int tag; union U { int i; double d; } u; };
int main(){ std::vector<V> v; v.push_back({0, {.i = 5}}); v.push_back({1, {.d = 2.5}}); for (auto& x : v) if (x.tag == 0) std::cout << x.u.i; else std::cout << x.u.d; return 0; }
