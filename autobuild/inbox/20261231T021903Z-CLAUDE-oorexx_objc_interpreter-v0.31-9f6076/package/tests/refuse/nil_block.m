// expect NIL_BLOCK 3
#import <Foundation/Foundation.h>
int main() { void (^b)(void) = nil; b(); return 0; }
