 #define SQ(x) ((x)*(x))
#define MAX(a,b) ((a)>(b)?(a):(b))
#define STR(x) #x
#define CAT(a,b) a##b
#define N 7
int main(){ std::cout<<SQ(3)<<MAX(2,5)<<STR(a b)<<CAT(1,2)<<N; return 0; }
