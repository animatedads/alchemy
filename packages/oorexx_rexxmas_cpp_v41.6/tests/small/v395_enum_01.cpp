 enum E { A, B };
int main(){ E e = A; std::cout << (e - 1 < 0) << (A - 1 < 0) << sizeof(e) << std::is_unsigned_v<std::underlying_type_t<E>>; return 0; }
