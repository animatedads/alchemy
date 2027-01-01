int main(){ auto u = std::make_unique<int>(1); u = std::make_unique<int>(2); *u = 5; std::cout << *u; return 0; }
