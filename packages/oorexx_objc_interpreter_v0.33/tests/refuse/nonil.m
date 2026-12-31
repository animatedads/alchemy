// expect NO_NIL 3
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = [NSArray arrayWithObjects:@1, @2]; return (int)a.count; } }
