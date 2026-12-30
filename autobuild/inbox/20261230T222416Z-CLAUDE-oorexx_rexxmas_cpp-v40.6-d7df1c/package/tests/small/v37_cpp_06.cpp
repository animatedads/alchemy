 #define MULTI(a) do { a += 1; \
 a += 2; } while(0)
int f(){ int x=0; MULTI(x); return x; }
int main(){ std::cout<<f(); assert(1+1==2); static_assert(sizeof(int)==4, "int"); static_assert(true); return 0; }
