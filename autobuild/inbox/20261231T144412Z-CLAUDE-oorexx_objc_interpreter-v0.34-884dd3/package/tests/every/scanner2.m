#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSScanner *s=[NSScanner scannerWithString:@"name: Bob; age: 42; ratio: 0.5"]; NSString *k=nil,*v=nil; while(![s isAtEnd]) { [s scanUpToString:@":" intoString:&k]; [s scanString:@":" intoString:NULL]; [s scanUpToString:@";" intoString:&v]; [s scanString:@";" intoString:nil]; printf("[%s=%s]",[k UTF8String],[v UTF8String]); } printf("\n"); s=[NSScanner scannerWithString:@"x12"]; int n=7; printf("%d %d %lu\n",[s scanInt:&n],n,(unsigned long)s.scanLocation);
} return 0; }
