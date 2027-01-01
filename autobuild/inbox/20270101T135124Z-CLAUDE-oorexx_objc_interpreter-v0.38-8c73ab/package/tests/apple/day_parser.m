#import <Foundation/Foundation.h>
typedef void (^Then)(id, NSError *); 
@interface Pr : NSObject + (instancetype)of:(void (^)(void (^ok)(id), void (^no)(NSError *)))w; - (Pr *)then:(id (^)(id))f; - (void)done:(Then)f; @end
@implementation Pr { id _v; NSError *_e; BOOL _set; NSMutableArray<Then> *_w; }
- (instancetype)init { if (self = [super init]) _w = [NSMutableArray array]; return self; }
- (void)settle:(id)v err:(NSError *)e { if (_set) return; _set = YES; _v = v; _e = e; for (Then t in _w) t(v, e); [_w removeAllObjects]; }
+ (instancetype)of:(void (^)(void (^)(id), void (^)(NSError *)))w { Pr *p = [self new]; w(^(id v) { [p settle:v err:nil]; }, ^(NSError *e) { [p settle:nil err:e]; }); return p; }
- (void)done:(Then)f { if (_set) f(_v, _e); else [_w addObject:[f copy]]; }
- (Pr *)then:(id (^)(id))f { return [Pr of:^(void (^ok)(id), void (^no)(NSError *)) { [self done:^(id v, NSError *e) { if (e) no(e); else { @try { ok(f(v)); } @catch (NSException *x) { no([NSError errorWithDomain:x.name code:1 userInfo:nil]); } } }]; }]; }
@end
@protocol Visitor; @protocol Nd <NSObject> - (double)accept:(id<Visitor>)v; @end
@interface Num : NSObject <Nd> @property double v; @end @interface Bin : NSObject <Nd> @property unichar op; @property (strong) id<Nd> l, r; @end
@protocol Visitor <NSObject> - (double)num:(Num *)n; - (double)bin:(Bin *)b; @end
@implementation Num - (double)accept:(id<Visitor>)v { return [v num:self]; } @end @implementation Bin - (double)accept:(id<Visitor>)v { return [v bin:self]; } @end
@interface Ev : NSObject <Visitor> @end @implementation Ev - (double)num:(Num *)n { return n.v; } - (double)bin:(Bin *)b { double x = [b.l accept:self], y = [b.r accept:self]; switch (b.op) { case '+': return x + y; case '-': return x - y; case '*': return x * y; case '/': if (y == 0) @throw [NSException exceptionWithName:@"Div" reason:nil userInfo:nil]; return x / y; default: return NAN; } } @end
@interface Pa : NSObject { NSString *_s; NSUInteger _p; } @end @implementation Pa - (id)initWith:(NSString *)s { if (self = [super init]) _s = [s copy]; return self; }
- (unichar)pk { while (_p < _s.length && [[NSCharacterSet whitespaceCharacterSet] characterIsMember:[_s characterAtIndex:_p]]) _p++; return _p < _s.length ? [_s characterAtIndex:_p] : 0; }
- (id<Nd>)atom { if ([self pk] == '(') { _p++; id<Nd> e = [self sum]; NSAssert([self pk] == ')', @"no )"); _p++; return e; } NSUInteger st = _p; while (_p < _s.length && (isdigit([_s characterAtIndex:_p]) || [_s characterAtIndex:_p] == '.')) _p++; Num *n = [Num new]; n.v = [[_s substringWithRange:NSMakeRange(st, _p - st)] doubleValue]; return n; }
- (id<Nd>)prod { id<Nd> l = [self atom]; unichar c; while ((c = [self pk]) == '*' || c == '/') { _p++; Bin *b = [Bin new]; b.op = c; b.l = l; b.r = [self atom]; l = b; } return l; }
- (id<Nd>)sum { id<Nd> l = [self prod]; for (unichar c = [self pk]; c == '+' || c == '-'; c = [self pk]) { _p++; Bin *b = [Bin new]; b.op = c; b.l = l; b.r = [self prod]; l = b; } return l; } @end
int main(void) { @autoreleasepool {
 [[[Pr of:^(void (^ok)(id), void (^no)(NSError *)) { ok(@4); }] then:^(id v) { return @([v intValue] * 3); }] done:^(id v, NSError *e) { printf("%d\n", [v intValue]); }];
 [[[Pr of:^(void (^ok)(id), void (^no)(NSError *)) { ok(@[]); }] then:^(id v) { return v[2]; }] done:^(id v, NSError *e) { printf("%s\n", e.domain.UTF8String); }];
 Ev *ev = [Ev new]; for (NSString *s in @[@"1+2*3", @"(1+2)*3 - 4/2", @"1/0"]) { @try { printf("%g\n", [[[[Pa alloc] initWith:s] sum] accept:ev]); } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); } }
 NSCalendar *c = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"]; NSDateComponents *k = [NSDateComponents new]; k.year = 2024; k.month = 2; k.day = 29; NSDate *d = [c dateFromComponents:k]; NSDateComponents *y = [NSDateComponents new]; y.year = 1; NSDateFormatter *f = [NSDateFormatter new]; f.timeZone = c.timeZone; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.dateFormat = @"EEE d MMM yyyy"; printf("%s\n", [f stringFromDate:[c dateByAddingComponents:y toDate:d options:0]].UTF8String);
 NSURL *u = [NSURL URLWithString:@"https://a.b/c/d.html?x=1&y=2#z"]; printf("%s %s %s %s %s\n", u.host.UTF8String, u.path.UTF8String, u.query.UTF8String, u.fragment.UTF8String, u.pathExtension.UTF8String);
 NSMutableData *m = [NSMutableData data]; uint16_t w = CFSwapInt16HostToBig(0x1234); [m appendBytes:&w length:sizeof w]; uint8_t raw[2]; [m getBytes:raw length:2]; printf("%02x%02x %s\n", raw[0], raw[1], [m base64EncodedStringWithOptions:0].UTF8String);
 NSInvocation *i = [NSInvocation invocationWithMethodSignature:[@"" methodSignatureForSelector:@selector(stringByAppendingString:)]]; i.target = @"ab"; i.selector = @selector(stringByAppendingString:); NSString *arg = @"cd"; [i setArgument:&arg atIndex:2]; [i invoke]; __unsafe_unretained NSString *r; [i getReturnValue:&r]; printf("%s\n", r.UTF8String);
 CFStringRef cs = CFStringCreateWithCString(NULL, "core", kCFStringEncodingUTF8); NSString *ns = CFBridgingRelease(cs); printf("%s %ld\n", ns.UTF8String, (long)CFStringGetLength((__bridge CFStringRef)ns)); CFTypeRef ct = CFBridgingRetain(@"kept"); CFRelease(ct);
 } return 0; }
