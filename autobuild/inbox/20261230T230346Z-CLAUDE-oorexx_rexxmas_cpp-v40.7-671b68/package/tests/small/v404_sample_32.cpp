 struct A {}; struct B : A {};
int main(){ std::cout << std::is_same_v<int, std::remove_const_t<const int>> << std::is_pointer_v<int*> << std::is_base_of_v<A, B> << sizeof(std::conditional_t<true, char, long>) << std::is_integral_v<bool> << '\n'; return 0; }
