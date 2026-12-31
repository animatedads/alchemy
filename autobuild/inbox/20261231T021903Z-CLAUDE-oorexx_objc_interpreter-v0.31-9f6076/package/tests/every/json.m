#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSDictionary *d=@{@"a":@1,@"b":@[@YES,@"x"]}; NSError *e=nil; NSData *j=[NSJSONSerialization dataWithJSONObject:d options:0 error:&e]; NSDictionary *q=[NSJSONSerialization JSONObjectWithData:j options:0 error:&e]; printf("%d %s\n",[q isEqual:d],[q[@"b"][1] UTF8String]);
} return 0; }
