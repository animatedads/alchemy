int main(){ auto u = std::make_unique<int>(7); auto w = std::move(u); int* p = w.get(); *p = 3; std::cout << *w << (u == nullptr); return 0; }
