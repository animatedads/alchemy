 #define TWICE(x) (2*(x))
#define STR(x) #x
#define JOIN(a,b) a##b

#undef foo
#undef SELF
int foo=1, SELF=2; const char* z="z";
#define foo foo
#define SELF (4+SELF)
int main(){ std::cout<<foo<<SELF<<TWICE(TWICE(2))<<STR(a "b\n" c)<<STR( x   +  y )<<STR()<<JOIN(,z); return 0; }
