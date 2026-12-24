#define BASE 4
#define TWICE (BASE + BASE)
int main() { int a=TWICE; 
#undef BASE
#define BASE 7
 return a+TWICE; }
