 
int main(){ unsigned a=7,b=9; std::cout<<std::uint64_t{a}*b<<(a>3? std::uint64_t{a}*b:0)<<std::int32_t{-3}<<std::size_t{4}<<uint8_t{65}<<std::ptrdiff_t{-1}<<long{3}<<double{2}<<(a>3?std::size_t{1}:std::size_t{2}); return 0; }
