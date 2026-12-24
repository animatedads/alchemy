#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSDictionary *d=@{@"a":@{@"b":@[@{@"v":@3},@{@"v":@4}]}}; printf("%s\n",[[[d valueForKeyPath:@"a.b.v"] componentsJoinedByString:@","] UTF8String]); printf("%d %d %d %d\n",[[d valueForKeyPath:@"a.b.@sum.v"] intValue],[[d valueForKeyPath:@"a.b.@max.v"] intValue],[[d valueForKeyPath:@"a.b.@count"] intValue],[[d valueForKeyPath:@"a.b.@avg.v"] intValue]);
} return 0; }
