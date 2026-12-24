#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSInteger a=5; NSUInteger b=7; NSLog(@"%ld %lu",(long)a,(unsigned long)b); CGFloat f=1.5; printf("%ld %lu %g\n",(long)a,(unsigned long)b,f);
} return 0; }
