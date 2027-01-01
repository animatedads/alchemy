 constexpr int square(int x) { return x * x; } int arr[square(3)]; template <int N> struct fact { static const int value = N * fact<N - 1>::value; }; template <> struct fact<0> { static const int value = 1; };
int main(){ std::cout << square(5) << sizeof(arr) / sizeof(int) << fact<5>::value << '\n'; return 0; }
