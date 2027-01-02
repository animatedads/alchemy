 template<class T> concept HasSize = requires(T t){ { t.size() } noexcept -> std::convertible_to<std::size_t>; };
int main(){ std::cout<<requires{ typename std::vector<int>::value_type; }<<requires(int x){ x + 1; }<<requires(int x){ { x + 1 } -> std::same_as<int>; }<<requires(int* p){ requires sizeof(*p) == 4; }<<requires{ requires false; }<<HasSize<std::string><<HasSize<int>; return 0; }
