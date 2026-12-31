#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSArray *p=@[@{@"n":@"b",@"a":@2},@{@"n":@"a",@"a":@2},@{@"n":@"c",@"a":@1}]; NSArray *s=[p sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES],[NSSortDescriptor sortDescriptorWithKey:@"n" ascending:YES]]]; for(NSDictionary *d in s) printf("%s",[d[@"n"] UTF8String]); printf("\n%d\n",[[p valueForKeyPath:@"@sum.a"] intValue]); printf("%s\n",[[[p valueForKey:@"n"] componentsJoinedByString:@"+"] UTF8String]);
} return 0; }
