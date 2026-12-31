 union U { int i; float f; char c[8]; };
int main(){ U u; u.i = 3; std::cout << u.i; u.f = 1.5f; std::cout << u.f << sizeof(U) << '\n'; return 0; }
