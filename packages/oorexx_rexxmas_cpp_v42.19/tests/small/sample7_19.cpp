 struct Q { short a, b; }; union U { Q s; int i; };
int main(){ U u{}; u.s = {1, 2}; U w = u; w.s.b = 7; std::swap(u, w); std::cout << u.s.b << w.s.b; u.i = 11; std::cout << u.i; return 0; }
