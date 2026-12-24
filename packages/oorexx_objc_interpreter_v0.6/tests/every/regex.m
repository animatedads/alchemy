#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSRegularExpression *r=[NSRegularExpression regularExpressionWithPattern:@"[0-9]+" options:0 error:nil]; NSString *s=@"a12b345"; NSArray *m=[r matchesInString:s options:0 range:NSMakeRange(0,s.length)]; for(NSTextCheckingResult *x in m) printf("%s\n",[[s substringWithRange:x.range] UTF8String]);
} return 0; }
