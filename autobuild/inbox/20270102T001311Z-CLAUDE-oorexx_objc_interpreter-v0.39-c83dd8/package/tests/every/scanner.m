#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSScanner *s=[NSScanner scannerWithString:@"12 apples 3.5"]; int n=0; NSString *w=nil; double d=0; [s scanInt:&n]; [s scanCharactersFromSet:[NSCharacterSet letterCharacterSet] intoString:&w]; [s scanDouble:&d]; printf("%d %s %.1f %d\n",n,[w UTF8String],d,[s isAtEnd]);
} return 0; }
