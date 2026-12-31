// -fno-objc-arc: CSV report, 2009 style
#import <Foundation/Foundation.h>
#ifndef __APPLE__
#define CFMutableStringRef id
#define CFStringAppendCharacters(s, c, n) [s appendString:[NSString stringWithCharacters:c length:n]]
#endif
@interface CSVReader : NSObject { NSString *_text; unichar _sep; NSUInteger _pos; id _delegate; }
- (id)initWithString:(NSString *)s separator:(unichar)c; - (void)setDelegate:(id)d; - (id)delegate; - (unsigned)parse;
@end
@interface NSObject (CSVReaderDelegate) - (void)reader:(CSVReader *)r didReadRow:(NSArray *)row number:(unsigned)n; @end
@implementation CSVReader
- (id)initWithString:(NSString *)s separator:(unichar)c { self = [super init]; if (self != nil) { _text = [s copy]; _sep = c; } return self; }
- (void)dealloc { [_text release]; _text = nil; [super dealloc]; }
- (void)setDelegate:(id)d { _delegate = d; }
- (id)delegate { return _delegate; }
- (NSString *)field:(BOOL *)last {
    NSMutableString *f = [[[NSMutableString alloc] init] autorelease]; BOOL quoted = NO; *last = YES; NSUInteger n = [_text length];
    while (_pos < n) {
        unichar c = [_text characterAtIndex:_pos++];
        if (quoted) { if (c == '"') { if (_pos < n && [_text characterAtIndex:_pos] == '"') { [f appendString:@"\""]; _pos++; } else quoted = NO; } else [f appendFormat:@"%C", c]; }
        else if (c == '"') quoted = YES;
        else if (c == _sep) { *last = NO; return f; }
        else if (c == '\n') return f;
        else if (c != '\r') CFStringAppendCharacters((CFMutableStringRef)f, &c, 1);
    }
    return f;
}
- (unsigned)parse {
    unsigned rows = 0;
    while (_pos < [_text length]) {
        NSAutoreleasePool *pool = [NSAutoreleasePool new]; NSMutableArray *row = [NSMutableArray array]; BOOL last;
        do [row addObject:[self field:&last]]; while (!last);
        if ([_delegate respondsToSelector:@selector(reader:didReadRow:number:)]) [_delegate reader:self didReadRow:row number:rows];
        rows++; [pool release];
    }
    return rows;
}
@end
@interface Report : NSObject { NSArray *header; NSMutableDictionary *totals; NSCountedSet *seen; NSMutableArray *bad; } - (NSString *)text; @end
@implementation Report
- (id)init { if (!(self = [super init])) return nil; totals = [[NSMutableDictionary alloc] initWithCapacity:4]; seen = [NSCountedSet new]; bad = [[NSMutableArray array] retain]; return self; }
- (void)dealloc { [header release]; [totals release]; [seen release]; [bad release]; [super dealloc]; }
- (void)reader:(CSVReader *)r didReadRow:(NSArray *)row number:(unsigned)n {
    if (n == 0) { header = [row retain]; return; }
    if ([row count] != [header count]) { [bad addObject:[NSNumber numberWithUnsignedInt:n]]; return; }
    NSDictionary *d = [NSDictionary dictionaryWithObjects:row forKeys:header]; NSString *k = [d objectForKey:@"region"];
    [seen addObject:k]; double v = [[d objectForKey:@"amount"] doubleValue];
    [totals setObject:[NSNumber numberWithDouble:[[totals objectForKey:k] doubleValue] + v] forKey:k];
}
static NSInteger byTotal(id a, id b, void *ctx) { NSDictionary *t = (NSDictionary *)ctx; NSComparisonResult r = [[t objectForKey:b] compare:[t objectForKey:a]]; return r != NSOrderedSame ? r : [a compare:b]; }
- (NSString *)text {
    NSMutableString *s = [NSMutableString string]; NSEnumerator *e = [[[totals allKeys] sortedArrayUsingFunction:byTotal context:totals] objectEnumerator]; NSString *k;
    while ((k = [e nextObject])) [s appendFormat:@"%-8s|%3u|%10.2f|\n", [k UTF8String], (unsigned)[seen countForObject:k], [[totals objectForKey:k] doubleValue]];
    [s appendFormat:@"bad rows: %@", [bad componentsJoinedByString:@", "]]; return s;
}
@end
int main(int argc, char **argv) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"sales.csv"]; NSError *err = nil;
    NSString *data = @"region,amount,\"comment\"\r\nNorth,10.50,\"said \"\"hi\"\", left\"\r\nSouth,20,\"two\nlines\"\r\nNorth,5.25,\r\nEast,1\r\n\"West, far\",30.125,x\r\n";
    if (![data writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&err]) { NSLog(@"%@", err); return 1; }
    NSString *back = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&err];
    CSVReader *r = [[CSVReader alloc] initWithString:back separator:',']; Report *rep = [[Report alloc] init]; [r setDelegate:rep];
    printf("%u rows\n", [r parse]); printf("%s\n", [[rep text] UTF8String]); [r release]; [rep release];
    printf("%d %d\n", [[NSFileManager defaultManager] removeItemAtPath:path error:&err], [[NSFileManager defaultManager] fileExistsAtPath:path]);
    [pool release]; return 0;
}
