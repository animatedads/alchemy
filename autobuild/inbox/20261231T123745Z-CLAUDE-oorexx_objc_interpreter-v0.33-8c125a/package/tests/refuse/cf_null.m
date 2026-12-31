// expect NULL_POINTER 3
#import <Foundation/Foundation.h>
int main(void) { CFStringRef a = CFStringCreateWithCString(NULL, "x", kCFStringEncodingUTF8), b = CFStringCreateCopy(NULL, a); NSString *s = (NSString *)a; printf("%d %s\n", CFEqual(a, b), [s UTF8String]); CFRelease(a); CFRelease(b); CFStringGetLength(NULL); return 0; }
