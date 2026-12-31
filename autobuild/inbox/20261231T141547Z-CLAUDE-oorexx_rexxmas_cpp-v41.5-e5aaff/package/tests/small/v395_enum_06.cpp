 namespace N { enum E { x, y = 3 }; } struct M { enum class Q : short { q0, q1 = -1 }; }; struct S { N::E f : 2; M::Q g : 4; };
int main(){ N::E e = N::y; S s; s.f = N::y; s.g = M::Q::q1; std::cout << s.f << int(s.g) << std::is_unsigned_v<std::underlying_type_t<N::E>> << std::is_signed_v<std::underlying_type_t<M::Q>> << (e - 3 < 0); return 0; }
