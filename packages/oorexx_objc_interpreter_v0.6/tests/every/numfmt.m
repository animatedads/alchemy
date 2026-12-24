#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSNumberFormatter *f=[[NSNumberFormatter alloc] init]; f.numberStyle=NSNumberFormatterDecimalStyle; NSNumber *n=[f numberFromString:@"42"]; printf("%d\n",[n intValue]);
} return 0; }
