int main(){ auto u = std::make_shared<int>(7); auto w = u; int* p = u.get(); u.reset(); *p = 8; std::cout << *w << *p; return 0; }
