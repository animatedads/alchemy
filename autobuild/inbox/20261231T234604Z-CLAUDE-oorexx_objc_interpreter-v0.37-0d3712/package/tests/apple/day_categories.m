#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface NSString (X) - (BOOL)x_blank; - (NSString *)x_rev; @end
@implementation NSString (X) - (BOOL)x_blank { return [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length == 0; }
- (NSString *)x_rev { NSMutableString *r = [NSMutableString stringWithCapacity:self.length]; [self enumerateSubstringsInRange:NSMakeRange(0, self.length) options:NSStringEnumerationReverse | NSStringEnumerationByComposedCharacterSequences usingBlock:^(NSString *s, NSRange a, NSRange b, BOOL *stop) { [r appendString:s]; }]; return r; } @end
@interface NSArray<T> (F) - (NSArray *)map:(id (^)(T))f; - (NSArray<T> *)keep:(BOOL (^)(T))f; - (id)fold:(id)z with:(id (^)(id, T))f; @end
@implementation NSArray (F) - (NSArray *)map:(id (^)(id))f { NSMutableArray *r = [NSMutableArray arrayWithCapacity:self.count]; for (id x in self) [r addObject:f(x) ?: [NSNull null]]; return [r copy]; }
- (NSArray *)keep:(BOOL (^)(id))f { return [self objectsAtIndexes:[self indexesOfObjectsPassingTest:^BOOL(id o, NSUInteger i, BOOL *s) { return f(o); }]]; }
- (id)fold:(id)z with:(id (^)(id, id))f { id r = z; for (id x in self) r = f(r, x); return r; } @end
@interface NSObject (Tag) @property (nonatomic, copy) NSString *tag; @end
static char TagKey; @implementation NSObject (Tag) - (NSString *)tag { return objc_getAssociatedObject(self, &TagKey); } - (void)setTag:(NSString *)t { objc_setAssociatedObject(self, &TagKey, t, OBJC_ASSOCIATION_COPY_NONATOMIC); } @end
@interface Lru : NSObject - (instancetype)initWithCapacity:(NSUInteger)n; - (id)objectForKeyedSubscript:(id<NSCopying>)k; - (void)setObject:(id)o forKeyedSubscript:(id<NSCopying>)k; @end
@implementation Lru { NSUInteger _cap; NSMutableDictionary *_d; NSMutableOrderedSet *_o; }
- (instancetype)init { return [self initWithCapacity:2]; }
- (instancetype)initWithCapacity:(NSUInteger)n { if ((self = [super init])) { _cap = n; _d = [NSMutableDictionary dictionary]; _o = [NSMutableOrderedSet orderedSet]; } return self; }
- (id)objectForKeyedSubscript:(id)k { id v = _d[k]; if (v) { [_o removeObject:k]; [_o addObject:k]; } return v; }
- (void)setObject:(id)o forKeyedSubscript:(id)k { [_o removeObject:k]; if (!o) { [_d removeObjectForKey:k]; return; } _d[k] = o; [_o addObject:k]; while (_o.count > _cap) { id old = _o.firstObject; [_o removeObjectAtIndex:0]; [_d removeObjectForKey:old]; } } @end
static NSString *join(NSString *first, ...) NS_REQUIRES_NIL_TERMINATION; static NSString *join(NSString *first, ...) { va_list ap; va_start(ap, first); NSMutableArray *a = [NSMutableArray new]; for (NSString *s = first; s != nil; s = va_arg(ap, NSString *)) [a addObject:s]; va_end(ap); return [a componentsJoinedByString:@"-"]; }
int main(void) { @autoreleasepool {
 printf("%d %d %s\n", [@"  \n" x_blank], [@"a" x_blank], [@"héllo" x_rev].UTF8String);
 NSArray *n = @[@1, @2, @3, @4]; NSLog(@"%@ %@ %@", [n map:^(NSNumber *x) { return @(x.intValue * 2); }], [n keep:^BOOL(NSNumber *x) { return x.intValue % 2 == 0; }], [n fold:@0 with:^(NSNumber *a, NSNumber *b) { return @(a.intValue + b.intValue); }]);
 NSObject *o = [NSObject new]; o.tag = @"t1"; printf("%s\n", o.tag.UTF8String); o.tag = nil; printf("%d\n", o.tag == nil);
 Lru *l = [Lru new]; l[@"a"] = @1; l[@"b"] = @2; (void)l[@"a"]; l[@"c"] = @3; printf("%d %d %d\n", l[@"a"] != nil, l[@"b"] != nil, l[@"c"] != nil); l[@"a"] = nil; printf("%d\n", l[@"a"] == nil);
 printf("%s\n", join(@"x", @"y", @"z", nil).UTF8String);
 NSString *s = @"key1=val1&key2=val%202&flag"; NSMutableDictionary *q = [NSMutableDictionary dictionary]; for (NSString *p in [s componentsSeparatedByString:@"&"]) { NSArray *kv = [p componentsSeparatedByString:@"="]; q[kv[0]] = kv.count > 1 ? [kv[1] stringByRemovingPercentEncoding] : @""; } NSLog(@"%@", q);
 NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"(\\w+)@(\\w+)\\.com" options:0 error:nil]; [re enumerateMatchesInString:@"ann@x.com, bob@y.com" options:0 range:NSMakeRange(0, 20) usingBlock:^(NSTextCheckingResult *r, NSMatchingFlags f, BOOL *stop) { printf("%s ", [@"ann@x.com, bob@y.com" substringWithRange:[r rangeAtIndex:1]].UTF8String); }]; printf("\n");
 printf("%s|%s|%s\n", [NSString stringWithFormat:@"%-6s|%6.2f|%05d", "ab", 3.14159, 42].UTF8String, [NSString stringWithFormat:@"%#x %o %e", 255, 8, 12345.678].UTF8String, [NSString stringWithFormat:@"%@ %%", @[@"q"]].UTF8String);
 NSScanner *sc = [NSScanner scannerWithString:@"width: 12.5 px"]; NSString *w = nil; double d = 0; [sc scanUpToString:@":" intoString:&w]; [sc scanString:@":" intoString:NULL]; [sc scanDouble:&d]; printf("%s %g %d\n", w.UTF8String, d, sc.isAtEnd);
 } return 0; }
