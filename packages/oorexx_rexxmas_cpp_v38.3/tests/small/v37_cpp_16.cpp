 #define OP(o) (6 o 2)
#define CALL(f, x) f(x)
#define ADD(a,b) ((a)+(b))
#define APPLY(m, ...) m(__VA_ARGS__)
#define ITEMS X(1) X(2) X(3)
#define X(n) n*n,
int LIST[] = { ITEMS };
#undef X
int sq(int x){ return x*x; }
int main(){ std::cout<<OP(+)<<OP(-)<<CALL(sq, 4)<<APPLY(ADD, 1, 2)<<LIST[1]; return 0; }
