 #define X 3
#if X > 2 && defined(X)
#define A 1
#elif X == 1
#define A 2
#else
#define A 3
#endif
#ifdef Y
#define B 1
#else
#define B 0
#endif
#ifndef Y
#define C 5
#endif
int main(){ std::cout<<A<<B<<C; return 0; }
