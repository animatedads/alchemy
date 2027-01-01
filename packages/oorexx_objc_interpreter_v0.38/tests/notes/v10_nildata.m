// expect NIL_DATA 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSData*d=nil;
NSString*s=[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding]; printf("%d\n",(int)s.length); } return 0; }
