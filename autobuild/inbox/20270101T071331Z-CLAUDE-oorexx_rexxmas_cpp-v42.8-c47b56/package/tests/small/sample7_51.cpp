int main(){ auto u = std::make_shared<int>(7); int* p = u.get(); *p = 8; std::cout << *u; return 0; }
