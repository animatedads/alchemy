// expect NULL_CALL 4
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { int (*f)(int) = NULL; return f(1); }
