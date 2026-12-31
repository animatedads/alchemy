#import <Foundation/Foundation.h>
/* pointers into an object: how long they are good */
#ifndef NS_RETURNS_INNER_POINTER
#define NS_RETURNS_INNER_POINTER __attribute__((objc_returns_inner_pointer))
#endif
@interface Box : NSObject { char buf[4]; }
- (const char *)inner NS_RETURNS_INNER_POINTER;
- (const char *)plain;
- (int)first;
@end
@implementation Box
- (id)init { if ((self = [super init])) { buf[0] = 'a'; buf[1] = 0; } return self; }
- (const char *)inner { return buf; }
- (const char *)plain { return buf; }
- (int)first { return [self inner][0]; }
- (void)dealloc { printf("dealloc\n"); }
@end
int main(void) {
  @autoreleasepool {
    { const char *p = [[[Box alloc] init] inner]; printf("temporary %s\n", p); }
    printf("end 1\n");
    { Box *b = [[Box alloc] init]; const char *p = [b inner]; b = nil; printf("local %s\n", p); }
    printf("end 2\n");
    { Box *b = [[Box alloc] init]; printf("%d\n", [b plain][0]); b = nil; printf("plain\n"); }
    { Box *b = [[Box alloc] init]; printf("%d\n", [b first]); b = nil; printf("self\n"); }
    @autoreleasepool { Box *b = [[Box alloc] init]; [b inner]; b = nil; printf("inner pool ends\n"); }
    const unsigned char *q = [[@"wxyz" dataUsingEncoding:NSUTF8StringEncoding] bytes];
    printf("%c%c\n", q[0], q[3]);
    NSMutableData *d = [NSMutableData dataWithLength:6];
    unsigned char *w = d.mutableBytes; const unsigned char *r = d.bytes;
    for (int i = 0; i < 6; i++) w[i] = i * i;
    printf("%d %d %d\n", r[2], r[5], d.mutableBytes == (void *)w);
    [d setLength:4]; w[3] = 77; printf("%d %d %lu\n", r[3], ((const unsigned char *)d.bytes)[3], (unsigned long)d.length);
    [d replaceBytesInRange:NSMakeRange(1, 2) withBytes:"AB"]; printf("%c%c %d\n", r[1], r[2], r[3]);
    [d replaceBytesInRange:NSMakeRange(1, 2) withBytes:"xyz" length:3]; [d appendBytes:"!" length:1];
    printf("%s\n", d.description.UTF8String);
    [d resetBytesInRange:NSMakeRange(2, 4)]; printf("%s\n", d.description.UTF8String);
    int sum = 0; for (int i = 0; i < 300; i++) sum += ((const unsigned char *)d.bytes)[i % d.length]; printf("%d\n", sum);
    printf("pool ends\n");
  }
  printf("after\n");
  return 0;
}
