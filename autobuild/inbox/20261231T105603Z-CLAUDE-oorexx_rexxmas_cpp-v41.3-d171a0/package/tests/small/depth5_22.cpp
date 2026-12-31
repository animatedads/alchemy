 struct Pt { int x, y; ~Pt() {} };
int main(){ alignas(16) char buf[sizeof(Pt)]; Pt* p = new (buf) Pt{3, 4}; int v = p->x + p->y; p->~Pt(); std::cout << v << '\n'; return 0; }
