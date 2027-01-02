// expect DEADLOCK 4 arc
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
static dispatch_once_t o; static void f(void) { dispatch_once(&o, ^{ f(); }); } int main(void) { f(); return 0; }
