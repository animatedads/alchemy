// expect UNSUPPORTED 3
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSString*s=@"😀x"; NSString*h=[s substringToIndex:1];
printf("%s",h.UTF8String); } return 0; }
