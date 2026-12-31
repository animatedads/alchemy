#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
int main(){ @autoreleasepool{ NSString*s=@"naïve café €5 😀"; printf("%lu %lu\n",(unsigned long)s.length,(unsigned long)[s lengthOfBytesUsingEncoding:NSUTF8StringEncoding]); printf("%s\n",[s substringToIndex:5].UTF8String); printf("%x %x\n",[s characterAtIndex:2],[s characterAtIndex:14]); printf("%s\n",[s uppercaseString].UTF8String); NSRange r=[s rangeOfString:@"€"]; printf("%lu %lu\n",(unsigned long)r.location,(unsigned long)r.length); printf("%s\n",[@"café" stringByReplacingOccurrencesOfString:@"é" withString:@"e"].UTF8String); } return 0; }
