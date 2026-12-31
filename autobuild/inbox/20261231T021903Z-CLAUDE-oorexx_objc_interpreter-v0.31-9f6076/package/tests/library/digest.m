#import <Foundation/Foundation.h>
#import <CommonCrypto/CommonDigest.h>
/* the usual way to name a file after its contents */
@interface NSData (Digest)
- (NSString *)sha256;
@end
@implementation NSData (Digest)
- (NSString *)sha256 {
  unsigned char h[CC_SHA256_DIGEST_LENGTH];
  CC_SHA256(self.bytes, (CC_LONG)self.length, h);
  NSMutableString *s = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
  for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [s appendFormat:@"%02x", h[i]];
  return s;
}
@end
int main(void) {
  @autoreleasepool {
    printf("%s\n", [[@"abc" dataUsingEncoding:NSUTF8StringEncoding] sha256].UTF8String);
    printf("%s\n", [[NSData data] sha256].UTF8String);
    printf("%s\n", [[@"caf\u00e9" dataUsingEncoding:NSUTF8StringEncoding] sha256].UTF8String);
    NSMutableData *d = [NSMutableData dataWithLength:CC_SHA256_DIGEST_LENGTH];
    const char *t = "abc"; unsigned char *r = CC_SHA256(t, 3, d.mutableBytes);
    printf("%02x %02x %d\n", r[0], ((unsigned char *)d.mutableBytes)[31], r == d.mutableBytes);
    unsigned char *m = malloc(CC_SHA256_DIGEST_LENGTH); CC_SHA256("", 0, m); printf("%02x\n", m[31]); free(m);
  }
  return 0;
}
