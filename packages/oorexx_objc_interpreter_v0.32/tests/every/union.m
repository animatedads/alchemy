#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
union U { int i; char c[4]; } u; u.i=65; printf("%d\n",u.i); typedef struct { union { int a; int b; }; int k; } T; T t; t.a=3; t.k=1; printf("%d\n",t.a+t.k);
} return 0; }
