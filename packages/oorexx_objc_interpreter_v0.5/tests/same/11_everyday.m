#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#define LIMIT 3
typedef NS_OPTIONS(NSUInteger, Mask) { MaskNone = 0, MaskA = 1 << 0, MaskB = 1 << 1, MaskAll = MaskA | MaskB };
typedef void (^Done)(NSString *result, NSError *error);
@interface NSString (Extra)
- (NSString *)reversed;
- (BOOL)isPalindrome;
@end
@implementation NSString (Extra)
- (NSString *)reversed { NSMutableString *r = [NSMutableString stringWithCapacity:self.length]; for (NSInteger i = (NSInteger)self.length - 1; i >= 0; i--) [r appendFormat:@"%C", [self characterAtIndex:i]]; return r; }
- (BOOL)isPalindrome { return [self isEqualToString:[self reversed]]; }
@end
@interface Config : NSObject
@property (nonatomic, strong) NSMutableDictionary *values;
+ (instancetype)shared;
@end
@implementation Config
+ (instancetype)shared { static Config *it = nil; static dispatch_once_t once; dispatch_once(&once, ^{ it = [[self alloc] init]; printf("made\n"); }); return it; }
- (instancetype)init { self = [super init]; if (self != nil) { _values = [@{} mutableCopy]; } return self; }
- (id)objectForKeyedSubscript:(NSString *)k { return self.values[k]; }
- (void)setObject:(id)o forKeyedSubscript:(NSString *)k { self.values[k] = o; }
@end
@interface Shape : NSObject { @protected double _w; }
- (double)area;
@end
@implementation Shape
- (double)area { [self doesNotRecognizeSelector:_cmd]; return 0; }
@end
@interface Square : Shape
- (id)initWithSide:(double)s;
@end
@implementation Square
- (id)initWithSide:(double)s { if (!(self = [super init])) return nil; _w = s; return self; }
- (double)area { return _w * _w; }
- (BOOL)isEqual:(id)other { if (other == self) return YES; if (![other isKindOfClass:[Square class]]) return NO; return ((Square *)other)->_w == _w; }
- (NSUInteger)hash { return (NSUInteger)_w; }
@end
static void fetch(NSString *what, Done done) {
  if (what.length == 0) { done(nil, [NSError errorWithDomain:@"fetch" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"nothing asked"}]); return; }
  done([what stringByAppendingString:@"!"], nil);
}
static const char *names[] = {"zero", "one", "two"};
int main(int argc, char **argv) {
  @autoreleasepool {
    NSLog(@"%@ %d %d", [@"stressed" reversed], [@"level" isPalindrome], [@"levels" isPalindrome]);
    [Config shared][@"a"] = @1; NSLog(@"%@ %d", [Config shared][@"a"], [Config shared] == [Config shared]);
    NSArray *shapes = @[[[Square alloc] initWithSide:2], [[Square alloc] initWithSide:3], [Shape new]];
    for (Shape *s in shapes) { @try { NSLog(@"%.1f", [s area]); } @catch (NSException *e) { NSLog(@"%@", e.name); } }
    NSLog(@"%lu %d", (unsigned long)[shapes indexOfObject:[[Square alloc] initWithSide:3]], [shapes containsObject:[[Square alloc] initWithSide:4]]);
    Done d = ^(NSString *r, NSError *e) { if (e) { NSLog(@"error %ld %@", (long)e.code, e.localizedDescription); } else { NSLog(@"got %@", r); } };
    fetch(@"it", d); fetch(@"", d);
    Mask m = MaskA; m |= MaskB; NSLog(@"%d %d", (m & MaskB) != 0, m == MaskAll);
    for (int i = 0; i < LIMIT; i++) printf("%s ", names[i]); printf("\n");
    __block NSUInteger total = 0; [@{@"x": @1, @"y": @2} enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) { total += [v unsignedIntegerValue]; }]; NSLog(@"%lu", (unsigned long)total);
    NSMutableArray *q = [NSMutableArray arrayWithArray:@[@3, @1, @2]]; [q sortUsingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) { if (a.intValue < b.intValue) return NSOrderedAscending; if (a.intValue > b.intValue) return NSOrderedDescending; return NSOrderedSame; }];
    NSLog(@"%@", [q componentsJoinedByString:@" < "]);
    int k = 10; while (k --> 7) { if (k == 8) continue; printf("%d ", k); } printf("\n");
    id thing = @"str"; NSLog(@"%@", [thing isKindOfClass:[NSString class]] ? @"string" : [thing isKindOfClass:[NSNumber class]] ? @"number" : @"other");
    NSLog(@"%5.1f|%-6d|%06.2f|%@", 3.14159, 42, 2.5, [NSNull null] == [NSNull null] ? @"null" : @"?");
    NSArray *nested = @[@[@1, @2], @[@3]]; NSLog(@"%@ %@", nested[0][1], [nested.lastObject firstObject]);
    char buf = 'x'; printf("%c%c\n", buf, buf + 1); NSLog(@"%s", "c string");
  }
  return 0;
}
