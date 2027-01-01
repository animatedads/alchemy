 #include <cstring>
int main(){ std::cout << typeid(int).name() << typeid(std::string).name() << typeid(3.5).name() << '\n'; int v = 300; char c = static_cast<char>(v); const int k = 5; int* pk = const_cast<int*>(&k); float f = 1.5f; std::uint32_t bits; std::memcpy(&bits, &f, 4); std::cout << (int)c << *pk << bits << '\n'; return 0; }
