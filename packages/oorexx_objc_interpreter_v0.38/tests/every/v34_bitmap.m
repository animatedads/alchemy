#import <Foundation/Foundation.h>
static void show(NSCharacterSet *s) {
  NSData *d = [s bitmapRepresentation];
  const unsigned char *p = [d bytes];
  int n = 0, i; for (i = 0; i < 1024 && i < [d length] * 8; i++) if (p[i >> 3] & (1 << (i & 7))) n++;
  NSCharacterSet *t = [NSCharacterSet characterSetWithBitmapRepresentation: d];
  printf("%d %d %d %d %d\n", n, [t characterIsMember: 'a'], [t characterIsMember: 'z'], [t characterIsMember: 0x100], [t characterIsMember: 0x101]);
}
int main(void) {
  @autoreleasepool {
    show([NSCharacterSet characterSetWithCharactersInString: @"abc"]);
    show([NSCharacterSet characterSetWithRange: NSMakeRange(0x100, 2)]);
    show([NSCharacterSet characterSetWithCharactersInString: @"a\u0101"]);
    NSMutableCharacterSet *m = [NSMutableCharacterSet characterSetWithCharactersInString: @"xy"];
    [m addCharactersInRange: NSMakeRange('a', 3)];
    show(m);
    unsigned char raw[2] = { 0, 0 };
    show([NSCharacterSet characterSetWithBitmapRepresentation: [NSData dataWithBytes: raw length: 2]]);
  }
  return 0;
}
