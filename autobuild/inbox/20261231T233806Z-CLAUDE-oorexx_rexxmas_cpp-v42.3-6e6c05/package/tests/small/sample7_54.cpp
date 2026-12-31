int main(){ auto u = std::make_unique<int>(7); auto w = std::move(u); std::cout << *w << (u == nullptr); return 0; }
