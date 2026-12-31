// expect WRONG_CLASS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
@try { [@"a,b" componentsSeparatedByCharactersInSet:(id)@","]; } @catch (id e) { }
} return 0; }
