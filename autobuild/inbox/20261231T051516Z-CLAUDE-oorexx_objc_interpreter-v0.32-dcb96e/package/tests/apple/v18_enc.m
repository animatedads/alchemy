#import <Foundation/Foundation.h>
static void hex(NSData *d) { if (!d) { printf("nil\n"); return; } const unsigned char *p = d.bytes; for (NSUInteger i = 0; i < d.length; i++) printf("%02x", p[i]); printf("\n"); }
static void txt(NSString *s) { printf("%s\n", s ? s.UTF8String : "nil"); }
int main(void) {
  @autoreleasepool {
    NSString *s = @"h\u00e9 \u20ac", *u = @"a\u00e9\U0001F600"; 
    NSStringEncoding e[] = {NSASCIIStringEncoding, NSUTF8StringEncoding, NSISOLatin1StringEncoding, NSWindowsCP1252StringEncoding, NSMacOSRomanStringEncoding, NSISOLatin2StringEncoding, NSWindowsCP1251StringEncoding, NSUTF16LittleEndianStringEncoding, NSUTF16BigEndianStringEncoding, NSUTF16StringEncoding, NSUTF32LittleEndianStringEncoding, NSUTF32BigEndianStringEncoding};
    for (int i = 0; i < 12; i++) { printf("%d ", i); hex([s dataUsingEncoding:e[i]]); hex([@"\u00e9t\u00e9" dataUsingEncoding:e[i]]); hex([u dataUsingEncoding:e[i]]); hex([@"ab" dataUsingEncoding:e[i]]); }
    unsigned char b[] = {'c', 0xe9, 0x80, 'z'}; for (int i = 0; i < 9; i++) { printf("%d ", i); txt([[NSString alloc] initWithBytes:b length:4 encoding:e[i]]); }
    txt([[NSString alloc] initWithBytes:b length:3 encoding:NSUTF16LittleEndianStringEncoding]);
    unsigned char w[] = {0xff, 0xfe, 'h', 0, 0xe9, 0}, v[] = {0xfe, 0xff, 0, 'h', 0, 0xe9}; txt([[NSString alloc] initWithBytes:w length:6 encoding:NSUTF16StringEncoding]); txt([[NSString alloc] initWithBytes:v length:6 encoding:NSUTF16StringEncoding]);
    const char *bad[] = {"\xc0\x80", "\xe2\x82", "\xed\xa0\x80", "\xf5\x80\x80\x80", "\xe2\x82\xac", "ok\xff"}; for (int i = 0; i < 6; i++) txt([[NSString alloc] initWithData:[NSData dataWithBytes:bad[i] length:strlen(bad[i])] encoding:NSUTF8StringEncoding]);
    const char *c = [@"\u00fcb" cStringUsingEncoding:NSISOLatin1StringEncoding]; printf("%d %02x\n", (int)strlen(c), (unsigned char)c[0]); txt([NSString stringWithCString:"\xfc" "b" encoding:NSISOLatin1StringEncoding]); txt([[NSString alloc] initWithCString:"\xfc" encoding:NSWindowsCP1252StringEncoding]); ;
    char o[8]; printf("%d ", [@"\u00fcb" getCString:o maxLength:8 encoding:NSISOLatin1StringEncoding]); printf("%02x%02x%02x ", (unsigned char)o[0], (unsigned char)o[1], (unsigned char)o[2]); printf("%d\n", [s getCString:o maxLength:8 encoding:NSISOLatin1StringEncoding]);
    for (int i = 0; i < 12; i++) if (i != 9) printf("%lu/%d ", (unsigned long)[s lengthOfBytesUsingEncoding:e[i]], [s canBeConvertedToEncoding:e[i]]); printf("\n");
    NSString *p = [NSTemporaryDirectory() stringByAppendingPathComponent:@"enc.txt"]; NSError *x = nil; printf("%d ", [@"caf\u00e9" writeToFile:p atomically:YES encoding:NSISOLatin1StringEncoding error:&x]); hex([NSData dataWithContentsOfFile:p]); txt([NSString stringWithContentsOfFile:p encoding:NSISOLatin1StringEncoding error:&x]); NSString *r = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:&x]; printf("%s %s %ld\n", r ? "read" : "nil", x.domain.UTF8String, (long)x.code);
    x = nil; printf("%d %ld\n", [s writeToFile:p atomically:YES encoding:NSASCIIStringEncoding error:&x], (long)x.code);
  }
  return 0;
}
