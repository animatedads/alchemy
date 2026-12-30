 enum X { big = 3000000000 }; enum D : unsigned { d1 = 1 }; enum L { l0 = 5000000000 }; enum Sm : unsigned char { sm = 255 }; namespace N { enum E { n = 2 }; }
int main(){ X x = big; L l = l0; D d = d1; std::cout << (-x) << ' ' << (+x) << ' ' << (~x) << ' ' << (-l) << ' ' << (-d) << ' ' << (~d) << ' ' << sizeof(-x) << sizeof(+l) << (-sm) << (~N::n) << (-N::n); return 0; }
