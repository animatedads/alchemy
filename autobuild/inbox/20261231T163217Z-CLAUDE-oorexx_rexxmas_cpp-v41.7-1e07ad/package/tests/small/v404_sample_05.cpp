 #include <bit>
int main(){ std::cout << std::popcount(0b1011u) << std::bit_width(17u) << std::has_single_bit(8u) << std::countl_zero(1u) << std::rotl(1u, 3) << '\n'; return 0; }
