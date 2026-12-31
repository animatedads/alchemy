#import <Foundation/Foundation.h>
#include <math.h>
#ifndef __APPLE__
#define nullable
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <time.h>
// a small database file: header, fixed records, index by hash; stdio and structs
#define MAGIC 0x53424431u
#pragma pack(push, 1)
typedef struct { uint32_t magic; uint16_t version; uint16_t count; uint32_t crc; } Header;
typedef struct { uint32_t key; int64_t when; float value; char tag[6]; uint8_t flags; } Record;
#pragma pack(pop)
_Static_assert(sizeof(Header) == 12, "header"); _Static_assert(sizeof(Record) == 23, "record");
static uint32_t crcTable[256];
static void crcInit(void) { for (uint32_t i = 0; i < 256; i++) { uint32_t c = i; for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1; crcTable[i] = c; } }
static uint32_t crc32_(uint32_t c, const void *p, size_t n) { const uint8_t *b = p; c = ~c; while (n--) c = crcTable[(c ^ *b++) & 0xff] ^ (c >> 8); return ~c; }
@interface RecordFile : NSObject
@property (readonly) NSUInteger count;
- (nullable instancetype)initWithPath:(NSString *)path error:(NSError **)error;
- (nullable NSDictionary *)recordForKey:(uint32_t)key;
@end
@implementation RecordFile { Record *_r; NSMapTable *_index; }
static NSError *posixError(NSString *what) { return [NSError errorWithDomain:NSPOSIXErrorDomain code:errno userInfo:@{ NSLocalizedDescriptionKey : what }]; }
+ (BOOL)write:(NSArray<NSArray *> *)rows to:(NSString *)path error:(NSError **)error {
    FILE *f = fopen(path.fileSystemRepresentation, "wb"); if (!f) { if (error) *error = posixError(@"open"); return NO; }
    Header h = { MAGIC, 2, (uint16_t)rows.count, 0 }; Record *all = calloc(rows.count, sizeof *all);
    for (NSUInteger i = 0; i < rows.count; i++) { all[i].key = [rows[i][0] unsignedIntValue]; all[i].when = [rows[i][1] longLongValue]; all[i].value = [rows[i][2] floatValue]; strncpy(all[i].tag, [rows[i][3] UTF8String], sizeof all[i].tag); all[i].flags = (uint8_t)(1u << i); }
    h.crc = crc32_(0, all, rows.count * sizeof *all);
    BOOL ok = fwrite(&h, sizeof h, 1, f) == 1 && fwrite(all, sizeof *all, rows.count, f) == rows.count; free(all); if (fclose(f) != 0) ok = NO; return ok;
}
- (instancetype)initWithPath:(NSString *)path error:(NSError **)error {
    if (!(self = [super init])) return nil;
    FILE *f = fopen(path.UTF8String, "rb"); if (f == NULL) { if (error) *error = posixError(@"open"); return nil; }
    Header h; if (fread(&h, sizeof h, 1, f) != 1 || h.magic != MAGIC) { fclose(f); if (error) *error = [NSError errorWithDomain:@"RecordFile" code:1 userInfo:nil]; return nil; }
    _r = malloc(h.count * sizeof(Record)); size_t got = fread(_r, sizeof(Record), h.count, f); fclose(f);
    if (got != h.count || crc32_(0, _r, got * sizeof(Record)) != h.crc) { if (error) *error = [NSError errorWithDomain:@"RecordFile" code:2 userInfo:nil]; return nil; }
    _count = got; _index = [NSMapTable strongToStrongObjectsMapTable]; for (size_t i = 0; i < got; i++) [_index setObject:@(i) forKey:@(_r[i].key)];
    return self;
}
- (void)dealloc { free(_r); }
- (NSDictionary *)recordForKey:(uint32_t)key {
    NSNumber *n = [_index objectForKey:@(key)]; if (!n) return nil; const Record *r = &_r[n.unsignedIntValue]; char t[7] = { 0 }; memcpy(t, r->tag, 6);
    time_t w = (time_t)r->when; struct tm tm; gmtime_r(&w, &tm); char b[32]; strftime(b, sizeof b, "%d %b %Y %H:%M", &tm);
    return @{ @"when" : @(b), @"value" : @(r->value), @"tag" : @(t), @"flags" : @(r->flags) };
}
@end
int main(void) { @autoreleasepool {
    crcInit(); printf("%08x\n", crc32_(0, "123456789", 9)); NSString *p = @"/tmp/records.db"; NSError *e = nil;
    if (![RecordFile write:@[ @[ @7, @0, @1.5, @"abc" ], @[ @42, @1767225600, @(-2.25), @"toolong" ], @[ @99, @951826554, @0.1, @"" ] ] to:p error:&e]) return 1;
    RecordFile *f = [[RecordFile alloc] initWithPath:p error:&e]; printf("%lu\n", (unsigned long)f.count);
    for (NSNumber *k in @[ @7, @42, @99, @1 ]) { NSDictionary *d = [f recordForKey:k.unsignedIntValue]; if (!d) { printf("%d: none\n", k.intValue); continue; } printf("%d: %s %g [%s] %#x\n", k.intValue, [d[@"when"] UTF8String], [d[@"value"] doubleValue], [d[@"tag"] UTF8String], [d[@"flags"] unsignedCharValue]); }
    NSMutableData *raw = [NSMutableData dataWithContentsOfFile:p]; printf("%lu\n", (unsigned long)raw.length); ((uint8_t *)raw.mutableBytes)[20] ^= 1; [raw writeToFile:p atomically:NO];
    printf("%d %ld\n", [[RecordFile alloc] initWithPath:p error:&e] == nil, (long)e.code); [@"short" writeToFile:p atomically:YES encoding:NSASCIIStringEncoding error:NULL]; printf("%d %ld\n", [[RecordFile alloc] initWithPath:p error:&e] == nil, (long)e.code);
    remove(p.UTF8String); printf("%d %s %ld\n", [[RecordFile alloc] initWithPath:p error:&e] == nil, e.domain.UTF8String, (long)e.code);
} return 0; }
