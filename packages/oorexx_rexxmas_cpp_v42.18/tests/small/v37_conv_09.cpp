 
int main(){ std::cout<<(5 <=> 3 > 0)<<(1.0 <=> 2.0 < 0)<<((2 <=> 2) == 0)<<(std::strong_ordering::less < 0)<<(std::is_eq(1 <=> 1))<<std::is_lt(1 <=> 2)<<(std::partial_ordering::unordered == (NAN <=> 1.0)); return 0; }
