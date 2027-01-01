int main(){ auto u = std::make_shared<int>(7); auto w = u; u.reset(); std::cout << *w; return 0; }
