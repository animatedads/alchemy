#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSDecimalNumber *a=[NSDecimalNumber decimalNumberWithString:@"0.1"]; NSDecimalNumber *b=[a decimalNumberByAdding:[NSDecimalNumber decimalNumberWithString:@"0.2"]]; printf("%s\n",[[b stringValue] UTF8String]);
} return 0; }
