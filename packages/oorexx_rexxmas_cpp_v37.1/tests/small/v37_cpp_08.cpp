 #if (3 * 4 == 12) && (7 / 2 == 3) && (7 % 2) && (1 << 4 == 16) && (~0 == -1) && (5 > 3 ? 1 : 0) && !0 && (0x10 == 16) && (010 == 8) && (0b11 == 3) && ('A' == 65) && (1'000 == 1000) && (2u > 1) && (true) && !false && !UNDEFINED_NAME
#define A 1
#else
#define A 0
#endif
#if 0
#error never
#elif INT_MAX > 1000 && CHAR_BIT == 8
#define B 2
#endif
#if 0 && (1/0)
#define C 0
#else
#define C 3
#endif
#ifdef NDEBUG
#define D 0
#elif defined(A) and not defined(Q)
#define D 4
#endif
int main(){ std::cout<<A<<B<<C<<D; return 0; }
