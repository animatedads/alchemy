#import <Foundation/Foundation.h>
@interface N : NSObject <NSCoding> { @public unsigned char raw[4]; } @property (strong) NSMutableArray *kids; @property (weak) N *up; @property NSRect box; @end
@implementation N
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.kids forKey:@"kids"]; [c encodeConditionalObject:self.up forKey:@"up"]; [c encodeBytes:raw length:4 forKey:@"raw"]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super init])) { _kids = [c decodeObjectForKey:@"kids"]; _up = [c decodeObjectForKey:@"up"]; NSUInteger n = 0; const uint8_t *b = [c decodeBytesForKey:@"raw" returnedLength:&n]; if (n == 4) memcpy(raw, b, 4); } return self; }
@end
int main(void) { @autoreleasepool {
  N *a = [N new], *b = [N new]; a.kids = [NSMutableArray arrayWithObject:b]; b.up = a; memcpy(b->raw, "abcd", 4);
  N *x = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:a]]; N *y = x.kids[0]; printf("%d %.4s\n", y.up == x, y->raw);
  y = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:b]]; printf("%d\n", y.up == nil);
  NSOperationQueue *q = [NSOperationQueue new]; q.name = @"mine"; [q addOperationWithBlock:^{ printf("%d %s\n", [NSOperationQueue currentQueue] == q, [NSOperationQueue currentQueue].name.UTF8String); }]; [q waitUntilAllOperationsAreFinished]; printf("%d\n", [NSOperationQueue currentQueue] == [NSOperationQueue mainQueue]);
  dispatch_sync(dispatch_get_global_queue(0, 0), ^{ }); 
  __block int n = 0; NSTimer *t = [NSTimer scheduledTimerWithTimeInterval:5 repeats:NO block:^(NSTimer *z) { n++; }]; [t setFireDate:[NSDate dateWithTimeIntervalSinceNow:0.01]]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%d\n", n);
  NSInvocation *v = [NSInvocation invocationWithMethodSignature:[NSMutableArray instanceMethodSignatureForSelector:@selector(addObject:)]]; NSMutableArray *l = [NSMutableArray array]; id o = @"z"; v.target = l; v.selector = @selector(addObject:); [v setArgument:&o atIndex:2]; [v retainArguments]; [NSTimer scheduledTimerWithTimeInterval:0.01 invocation:v repeats:NO]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%s\n", [l componentsJoinedByString:@","].UTF8String);
  NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d setValue:@"v" forKey:@"k"]; printf("%s\n", [[d valueForKey:@"k"] UTF8String]); @try { [[NSNull null] valueForKey:@"zz"]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
  NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy-MM-dd"; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; id g = nil; NSString *w = nil; printf("%s %d", [f stringForObjectValue:[NSDate dateWithTimeIntervalSince1970:0]].UTF8String, [f getObjectValue:&g forString:@"1970-01-02" errorDescription:&w]); printf(" %.0f %d\n", [g timeIntervalSince1970], [f getObjectValue:&g forString:@"x" errorDescription:&w]);
  printf("%s\n", [@"a b\u00e9%" stringByAddingPercentEscapesUsingEncoding:4].UTF8String);
  NSURL *u = [NSURL URLWithString:@"mailto:a@b.c"]; printf("%d %s\n", u.path == nil, u.resourceSpecifier.UTF8String);
} return 0; }
