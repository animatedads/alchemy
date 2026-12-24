// expect NSRangeException 4
#import <Foundation/Foundation.h>
int main() { NSRange r = NSMakeRange(0, 9); NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:nil];
[x firstMatchInString:@"abc" options:0 range:r]; return 0; }
