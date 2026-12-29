 enum E { A = -1, B }; enum F { C148 = 148, C149 }; struct S { F c : 8; int d : 8; };
int main(){ E e = B; std::cout << (e - 1 < 0) << std::is_signed_v<std::underlying_type_t<E>>; S s; s.c = C149; s.d = 149; std::cout << s.c << ' ' << s.d; return 0; }
