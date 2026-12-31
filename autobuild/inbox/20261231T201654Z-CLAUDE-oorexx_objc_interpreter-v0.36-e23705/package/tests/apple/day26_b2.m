// -fno-objc-arc  old-style networking client layer: request/response parser over NSData, delegate callbacks, state machine, NSError chains, timers, retained callbacks, target/action
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <string.h>
#include <stdlib.h>
@class HTTPConnection;
@protocol HTTPConnectionDelegate <NSObject>
@required - (void)connection:(HTTPConnection *)c didReceiveResponse:(int)status headers:(NSDictionary *)h;
@optional - (void)connection:(HTTPConnection *)c didReceiveData:(NSData *)d; - (void)connectionDidFinish:(HTTPConnection *)c; - (void)connection:(HTTPConnection *)c didFailWithError:(NSError *)e;
@end
typedef enum _State { StateStatusLine, StateHeaders, StateBody, StateChunkSize, StateChunk, StateChunkEnd, StateTrailer, StateDone, StateFailed } State;
@interface HTTPConnection : NSObject { NSMutableData *buffer; id <HTTPConnectionDelegate> delegate; struct { unsigned int data:1; unsigned int finish:1; unsigned int fail:1; } respondsTo; State state; NSMutableDictionary *headers; int status; long long left; NSString *lastHeader; }
@property (nonatomic, assign) id <HTTPConnectionDelegate> delegate; @property (nonatomic, readonly) State state; - (void)feed:(NSData *)d; - (void)close; @end
@interface HTTPConnection (Private) - (NSString *)takeLine; - (void)fail:(NSString *)why code:(int)c; @end
@implementation HTTPConnection
@synthesize state; @dynamic delegate;
- (id)init { if ((self = [super init])) { buffer = [[NSMutableData alloc] initWithCapacity:512]; headers = [[NSMutableDictionary alloc] init]; left = -1; } return self; }
- (void)dealloc { [buffer release], buffer = nil; [headers release]; [lastHeader release]; [super dealloc]; }
- (id <HTTPConnectionDelegate>)delegate { return delegate; }
- (void)setDelegate:(id <HTTPConnectionDelegate>)d { delegate = d; respondsTo.data = [d respondsToSelector:@selector(connection:didReceiveData:)]; respondsTo.finish = [d respondsToSelector:@selector(connectionDidFinish:)]; respondsTo.fail = !![d respondsToSelector:@selector(connection:didFailWithError:)]; }
- (void)deliver:(NSUInteger)n { if (!n) return; NSData *d = [buffer subdataWithRange:NSMakeRange(0, n)]; [buffer replaceBytesInRange:NSMakeRange(0, n) withBytes:NULL length:0]; if (respondsTo.data) [delegate connection:self didReceiveData:d]; }
- (void)finish { state = StateDone; if (respondsTo.finish) [delegate connectionDidFinish:self]; }
- (void)gotHeaders { NSString *te = [headers objectForKey:@"transfer-encoding"], *cl = [headers objectForKey:@"content-length"]; [delegate connection:self didReceiveResponse:status headers:headers]; if (te && [te caseInsensitiveCompare:@"chunked"] == NSOrderedSame) state = StateChunkSize; else if (status == 204 || status == 304) [self finish]; else { left = cl ? [cl longLongValue] : -1; state = StateBody; if (left == 0) [self finish]; } }
- (void)feed:(NSData *)d {
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; [buffer appendData:d]; NSString *l; [[self retain] autorelease];
  for (;;) switch (state) {
    case StateStatusLine: { if (!(l = [self takeLine])) goto out; int major, minor, used = 0; if (sscanf([l UTF8String], "HTTP/%d.%d %d%n", &major, &minor, &status, &used) != 3 || major != 1) { [self fail:l code:1]; goto out; } state = StateHeaders; break; }
    case StateHeaders: { if (!(l = [self takeLine])) goto out; if ([l length] == 0) { [self gotHeaders]; break; } unichar c0 = [l characterAtIndex:0]; if ((c0 == ' ' || c0 == '\t') && lastHeader) { [headers setObject:[[headers objectForKey:lastHeader] stringByAppendingFormat:@" %@", [l stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]] forKey:lastHeader]; break; } NSRange r = [l rangeOfString:@":"]; if (r.location == NSNotFound) { [self fail:[NSString stringWithFormat:@"bad header '%@'", l] code:2]; goto out; } NSString *k = [[l substringToIndex:r.location] lowercaseString], *v = [[l substringFromIndex:NSMaxRange(r)] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]], *old = [headers objectForKey:k]; [headers setObject:old ? [NSString stringWithFormat:@"%@, %@", old, v] : v forKey:k]; [lastHeader release]; lastHeader = [k retain]; break; }
    case StateBody: case StateChunk: { NSUInteger have = [buffer length]; if (!have) goto out; NSUInteger n = left < 0 ? have : MIN((NSUInteger)left, have); [self deliver:n]; if (left >= 0 && (left -= n) == 0) { if (state == StateBody) [self finish]; else state = StateChunkEnd; } break; }
    case StateChunkSize: { if (!(l = [self takeLine])) goto out; char *end; unsigned long n = strtoul([l UTF8String], &end, 16); if (end == [l UTF8String]) { [self fail:@"bad chunk" code:3]; goto out; } left = n; state = n ? StateChunk : StateTrailer; break; }
    case StateChunkEnd: if (![self takeLine]) goto out; state = StateChunkSize; break;
    case StateTrailer: if (!(l = [self takeLine])) goto out; if (![l length]) [self finish]; break;
    case StateDone: case StateFailed: default: goto out; }
out: [pool drain]; }
- (void)close { if (state == StateBody && left < 0) [self finish]; else if (state != StateDone && state != StateFailed) [self fail:@"closed early" code:4]; }
@end
@implementation HTTPConnection (Private)
- (NSString *)takeLine { const char *b = [buffer bytes]; NSUInteger n = [buffer length], i; for (i = 0; i + 1 < n; i++) if (b[i] == '\r' && b[i + 1] == '\n') { NSString *s = [[[NSString alloc] initWithBytes:b length:i encoding:NSISOLatin1StringEncoding] autorelease]; [buffer replaceBytesInRange:NSMakeRange(0, i + 2) withBytes:"" length:0]; return s; } return nil; }
- (void)fail:(NSString *)why code:(int)c { state = StateFailed; NSError *u = [NSError errorWithDomain:NSPOSIXErrorDomain code:c userInfo:nil]; NSError *e = [NSError errorWithDomain:@"HTTP" code:c * 10 userInfo:[NSDictionary dictionaryWithObjectsAndKeys:why, NSLocalizedDescriptionKey, u, NSUnderlyingErrorKey, nil]]; if (respondsTo.fail) [delegate connection:self didFailWithError:e]; }
@end
@interface Loader : NSObject <HTTPConnectionDelegate> { NSMutableData *body; id target; SEL action; HTTPConnection *conn; NSMutableArray *pieces; NSTimer *timer; } - (id)initWithPieces:(NSArray *)p target:(id)t action:(SEL)a; @end
@implementation Loader
- (id)initWithPieces:(NSArray *)p target:(id)t action:(SEL)a { if (self = [super init]) { target = t; action = a; pieces = [p mutableCopy]; body = [NSMutableData new]; conn = [HTTPConnection new]; conn.delegate = self; timer = [[NSTimer scheduledTimerWithTimeInterval:0.01 target:self selector:@selector(tick:) userInfo:@"t" repeats:YES] retain]; } return self; }
- (void)dealloc { conn.delegate = nil; [conn release]; [pieces release]; [body release]; [timer release]; printf("loader gone\n"); [super dealloc]; }
- (void)tick:(NSTimer *)t { if ([pieces count] == 0) { [conn close]; [t invalidate]; return; } id p = [[pieces objectAtIndex:0] retain]; [pieces removeObjectAtIndex:0]; [conn feed:[p dataUsingEncoding:NSUTF8StringEncoding]]; [p release]; }
- (void)connection:(HTTPConnection *)c didReceiveResponse:(int)s headers:(NSDictionary *)h { printf("%d", s); for (NSString *k in [[h allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf(" %s=<%s>", [k UTF8String], [[h objectForKey:k] UTF8String]); printf("\n"); }
- (void)connection:(HTTPConnection *)c didReceiveData:(NSData *)d { [body appendData:d]; }
- (void)connectionDidFinish:(HTTPConnection *)c { [target performSelector:action withObject:self withObject:body]; }
- (void)connection:(HTTPConnection *)c didFailWithError:(NSError *)e { [target performSelector:action withObject:self withObject:e]; }
@end
@interface App : NSObject { @public int waiting; } @end
@implementation App - (void)loader:(Loader *)l done:(id)r { if ([r isKindOfClass:[NSError class]]) printf("error %ld %s under %ld\n", (long)[r code], [[r localizedDescription] UTF8String], (long)[[[r userInfo] objectForKey:NSUnderlyingErrorKey] code]); else { NSString *s = [[NSString alloc] initWithData:r encoding:NSUTF8StringEncoding]; printf("body %lu '%s'\n", (unsigned long)[r length], [s UTF8String]); [s release]; } waiting--; } @end
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; App *app = [App new]; NSArray *runs = [NSArray arrayWithObjects:[NSArray arrayWithObjects:@"HTTP/1.1 200 OK\r\nContent-Le", @"ngth: 11\r\nX-A: 1\r\nx-a: 2\r\nX-Long: a\r\n  b\r\n\r\nhello", @" world!!", nil], [NSArray arrayWithObjects:@"HTTP/1.1 200 OK\r\nTransfer-Encoding: Chunked\r\n\r\n4\r\nWi", @"ki\r\n5;x=y\r\npedia\r", @"\nE\r\n in \r\n\r\nchunks\r\n0\r\nT: 1\r\n\r\n", nil], [NSArray arrayWithObjects:@"HTTP/1.0 404 No\r\n\r\nuntil ", @"the end", nil], [NSArray arrayWithObject:@"HTTP/1.1 204 N\r\n\r\n"], [NSArray arrayWithObject:@"SPDY what\r\n"], [NSArray arrayWithObject:@"HTTP/1.1 200 OK\r\nbroken\r\n"], [NSArray arrayWithObject:@"HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\nshort"], nil];
 for (NSArray *r in runs) { NSAutoreleasePool *p = [NSAutoreleasePool new]; app->waiting = 1; Loader *l = [[Loader alloc] initWithPieces:r target:app action:@selector(loader:done:)]; NSDate *lim = [NSDate dateWithTimeIntervalSinceNow:0.08]; while ([lim timeIntervalSinceNow] > 0) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:lim]; [l release]; printf("left %d\n", app->waiting); [p drain]; } [app release]; [pool drain]; return 0; }
