// expect LEAK 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 CFStringRef a = CFStringCreateWithCString(NULL, "leak", kCFStringEncodingUTF8);
 printf("%ld\n", (long)CFStringGetLength(a)); } return 0; }
