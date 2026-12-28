 #define LOG(f, ...) std::printf(f, __VA_ARGS__)
#define LOG0(f, ...) std::printf(f __VA_OPT__(,) __VA_ARGS__)
#define COUNT(...) (std::initializer_list<int>{__VA_ARGS__}.size())
int a=1,b=2,c=3;
int main(){ LOG("%d-%d", 1, 2); LOG0("x"); std::cout<<COUNT(a,b,c); return 0; }
