#import <Foundation/Foundation.h>
/* a tiny archive format: header, entries, checksums; written and read as bytes */
typedef struct __attribute__((packed)) { char magic[4]; uint16_t version; uint16_t count; uint32_t crc; } Header;
static uint32_t crc32_of(const uint8_t *p, size_t n) {
  static uint32_t table[256]; static BOOL made = NO;
  if (!made) { for (uint32_t i = 0; i < 256; i++) { uint32_t c = i; for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1; table[i] = c; } made = YES; }
  uint32_t c = ~0u; while (n--) c = table[(c ^ *p++) & 0xff] ^ (c >> 8); return ~c;
}
@interface Archive : NSObject { NSMutableDictionary *_files; NSMutableArray *_order; }
- (void)add:(NSData *)d as:(NSString *)name; - (NSData *)data; + (Archive *)archiveWithData:(NSData *)d error:(NSError **)e; - (NSArray *)names; - (NSData *)objectForKeyedSubscript:(NSString *)n;
@end
@implementation Archive
- (id)init { if ((self = [super init])) { _files = [NSMutableDictionary dictionary]; _order = [NSMutableArray array]; } return self; }
- (void)add:(NSData *)d as:(NSString *)name { if (!_files[name]) [_order addObject:name]; _files[name] = [d copy]; }
- (NSArray *)names { return [_order copy]; }
- (NSData *)objectForKeyedSubscript:(NSString *)n { return _files[n]; }
- (NSData *)data {
  NSMutableData *body = [NSMutableData data];
  for (NSString *n in _order) {
    const char *u = n.UTF8String; uint8_t len = strlen(u); uint32_t size = CFSwapInt32HostToBig((uint32_t)[_files[n] length]);
    [body appendBytes:&len length:1]; [body appendBytes:u length:len]; [body appendBytes:&size length:sizeof size]; [body appendData:_files[n]];
  }
  Header h = {{'A', 'R', 'C', '1'}, CFSwapInt16HostToBig(2), CFSwapInt16HostToBig(_order.count), CFSwapInt32HostToBig(crc32_of(body.bytes, body.length))};
  NSMutableData *all = [NSMutableData dataWithBytes:&h length:sizeof h]; [all appendData:body]; return all;
}
+ (Archive *)archiveWithData:(NSData *)d error:(NSError **)e {
  NSString *why = nil; Header h;
  if (d.length < sizeof h) why = @"too short";
  else {
    [d getBytes:&h length:sizeof h]; const uint8_t *p = (const uint8_t *)d.bytes + sizeof h, *end = (const uint8_t *)d.bytes + d.length;
    if (memcmp(h.magic, "ARC1", 4)) why = @"no archive";
    else if (crc32_of(p, end - p) != CFSwapInt32BigToHost(h.crc)) why = @"damaged";
    else {
      Archive *a = [self new];
      for (int i = 0; i < CFSwapInt16BigToHost(h.count); i++) {
        uint8_t len = *p++; NSString *n = [[NSString alloc] initWithBytes:p length:len encoding:NSUTF8StringEncoding]; p += len;
        uint32_t size; memcpy(&size, p, 4); size = CFSwapInt32BigToHost(size); p += 4; [a add:[NSData dataWithBytes:p length:size] as:n]; p += size;
      }
      return a;
    }
  }
  if (e) *e = [NSError errorWithDomain:@"Archive" code:1 userInfo:[NSDictionary dictionaryWithObject:why forKey:NSLocalizedDescriptionKey]];
  return nil;
}
@end
int main(void) {
  @autoreleasepool {
    printf("%08x %zu\n", crc32_of((const uint8_t *)"123456789", 9), sizeof(Header));
    Archive *a = [Archive new]; [a add:[@"hello" dataUsingEncoding:NSUTF8StringEncoding] as:@"a.txt"]; [a add:[NSData dataWithBytes:(uint8_t[]){0, 255, 128, 7} length:4] as:@"ü.bin"]; [a add:[NSData data] as:@"empty"];
    NSData *d = [a data]; const uint8_t *b = d.bytes; for (NSUInteger i = 0; i < d.length; i++) printf("%02x%s", b[i], i % 16 == 15 || i + 1 == d.length ? "\n" : " ");
    NSError *e = nil; Archive *r = [Archive archiveWithData:d error:&e]; printf("%s\n", [[r names] componentsJoinedByString:@"|"].UTF8String); printf("%d %lu\n", [r[@"ü.bin"] isEqualToData:a[@"ü.bin"]], (unsigned long)[r[@"empty"] length]);
    NSMutableData *bad = [d mutableCopy]; ((uint8_t *)bad.mutableBytes)[20] ^= 1; if (![Archive archiveWithData:bad error:&e]) printf("%s\n", e.localizedDescription.UTF8String);
    [bad replaceBytesInRange:NSMakeRange(0, 1) withBytes:"X"]; if (![Archive archiveWithData:bad error:&e]) printf("%s\n", [[e localizedDescription] UTF8String]);
    if (![Archive archiveWithData:[d subdataWithRange:NSMakeRange(0, 5)] error:NULL]) printf("short\n");
    printf("%s\n", [[d subdataWithRange:NSMakeRange(12, 9)] base64EncodedStringWithOptions:0].UTF8String);
    NSRange w = [d rangeOfData:[@"hello" dataUsingEncoding:NSASCIIStringEncoding] options:0 range:NSMakeRange(0, d.length)]; printf("%s\n", NSStringFromRange(w).UTF8String);
  }
  return 0;
}
