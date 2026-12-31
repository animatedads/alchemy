#import <Foundation/Foundation.h>
@interface W : NSObject @property NSMutableString *l; @end
@implementation W - (void)say:(NSString *)x { [self.l appendString:x]; } @end
int main(void) {
  @autoreleasepool {
    W *w = [W new]; w.l = [NSMutableString new]; NSRunLoop *r = [NSRunLoop currentRunLoop];
    [w performSelector:@selector(say:) withObject:@"a" afterDelay:0.01 inModes:@[@"mine"]]; [w performSelector:@selector(say:) withObject:@"b" afterDelay:0.01]; [w performSelector:@selector(say:) withObject:@"c" afterDelay:0.02 inModes:@[NSRunLoopCommonModes]];
    [r runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%s ", w.l.UTF8String); [r addTimer:[NSTimer timerWithTimeInterval:0.01 repeats:NO block:^(NSTimer *t) { [w say:@"t"]; }] forMode:@"mine"];
    NSDate *e = [NSDate dateWithTimeIntervalSinceNow:0.05]; while (e.timeIntervalSinceNow > 0 && [r runMode:@"mine" beforeDate:e]) ; printf("%s\n", w.l.UTF8String);
    NSNotificationCenter *c = [NSNotificationCenter defaultCenter]; NSOperationQueue *q = [NSOperationQueue new]; __block int n = 0;
    id a = [c addObserverForName:@"N" object:nil queue:nil usingBlock:^(NSNotification *x) { printf("nil:%d ", [NSThread isMainThread]); n++; }], b = [c addObserverForName:@"N" object:nil queue:q usingBlock:^(NSNotification *x) { printf("own:%d:%s ", [NSThread isMainThread], [x.object UTF8String]); n++; }], w3 = [c addObserverForName:@"N" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *x) { printf("main:%d ", [NSThread isMainThread]); n++; }];
    [c postNotificationName:@"N" object:@"o"]; printf("%d\n", n); [c removeObserver:a]; [c removeObserver:b]; [c removeObserver:w3];
    printf("%s %s\n", [@"\uff21\uff22\u00e9" stringByFoldingWithOptions:256 locale:nil].UTF8String, [@"\uff21\u00e9" stringByFoldingWithOptions:385 locale:nil].UTF8String);
    NSIndexSet *s = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(2, 9)]; __block int k = 0; printf("%s\n", [s indexesInRange:NSMakeRange(3, 6) options:NSEnumerationReverse passingTest:^BOOL(NSUInteger i, BOOL *stop) { if (++k == 3) *stop = YES; return YES; }].description.UTF8String);
    NSMutableArray *g = [NSMutableArray new]; [@[@1, @2, @3, @4] indexesOfObjectsWithOptions:2 passingTest:^BOOL(id o, NSUInteger i, BOOL *stop) { [g addObject:o]; *stop = g.count == 2; return YES; }]; printf("%s\n", [g componentsJoinedByString:@","].UTF8String);
    NSData *m = [@"abc" dataUsingEncoding:4]; {
    NSError *e = nil; NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"o2.bin"]; [[NSFileManager defaultManager] removeItemAtPath:path error:NULL]; printf("%d ", [m writeToFile:path options:2 error:&e]); printf("%d ", [m writeToFile:path options:2 error:&e]); printf("%ld ", (long)e.code); printf("%d\n", [m writeToFile:path options:0 error:&e]);
    }
    for (int k = 0; k < 16; k += 4) printf("%s ", [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:@[@"a/b"] options:k error:NULL] encoding:4].UTF8String); printf("%s\n", [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:@"a/b" options:12 error:NULL] encoding:4].UTF8String);
    for (int k = 0; k < 8; k++) { id x = [NSJSONSerialization JSONObjectWithData:[@"{\"a\":\"b\",\"c\":[\"d\"]}" dataUsingEncoding:4] options:k error:NULL]; printf("%d%d ", [x[@"a"] respondsToSelector:@selector(appendString:)], [x[@"c"][0] respondsToSelector:@selector(appendString:)]); } printf("\n");
    NSURL *u = [NSURL URLWithString:@"c?d" relativeToURL:[NSURL URLWithString:@"http://a/b/"]]; printf("%s %s\n", [NSURLComponents componentsWithURL:u resolvingAgainstBaseURL:YES].string.UTF8String, [NSURLComponents componentsWithURL:u resolvingAgainstBaseURL:NO].string.UTF8String);
  }
  return 0;
}
