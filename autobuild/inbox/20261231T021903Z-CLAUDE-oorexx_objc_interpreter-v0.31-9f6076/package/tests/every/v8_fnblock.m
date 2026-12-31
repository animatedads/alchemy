#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
static int (^adder(int a))(int){ return ^int(int b){ return a+b; }; }
static int add(int a,int b){ return a+b; } static int mul(int a,int b){ return a*b; }
static int (*pick(char c))(int,int){ return c=='+'?add:mul; }
typedef struct{ const char*n; int(*f)(int,int); } Op; static const Op ops[]={{"add",add},{"mul",mul}};
int main(){ printf("%d %d %d\n",adder(3)(4),pick('+')(2,5),pick('*')(2,5)); for(unsigned i=0;i<sizeof ops/sizeof*ops;i++) printf("%s=%d ",ops[i].n,ops[i].f(6,7)); puts(""); int(^t[2])(int)={adder(1),adder(2)}; printf("%d\n",t[0](1)+t[1](1)); return 0; }
