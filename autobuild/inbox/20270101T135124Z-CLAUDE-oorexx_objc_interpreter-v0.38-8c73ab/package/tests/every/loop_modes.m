#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    NSNotificationQueue *q = [NSNotificationQueue defaultQueue]; __block int n = 0; NSNotificationCenter *c = [NSNotificationCenter defaultCenter]; [c addObserverForName:@"N" object:nil queue:nil usingBlock:^(NSNotification *x) { n++; }];
    for (int s = 1; s <= 3; s++) for (int m = 0; m < 4; m++) { n = 0; for (int i = 0; i < 3; i++) [q enqueueNotification:[NSNotification notificationWithName:@"N" object:i < 2 ? @"a" : @"b"] postingStyle:s coalesceMask:m forModes:nil]; int now = n; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]]; printf("%d/%d ", now, n); } printf("\n");
    __block NSMutableString *l = [NSMutableString new]; NSRunLoop *r = [NSRunLoop currentRunLoop]; NSTimer *a = [NSTimer timerWithTimeInterval:0.01 repeats:NO block:^(NSTimer *t) { [l appendString:@"d"]; }], *b = [NSTimer timerWithTimeInterval:0.01 repeats:NO block:^(NSTimer *t) { [l appendString:@"m"]; }], *e = [NSTimer timerWithTimeInterval:0.01 repeats:NO block:^(NSTimer *t) { [l appendString:@"c"]; }];
    [r addTimer:a forMode:NSDefaultRunLoopMode]; [r addTimer:b forMode:@"mine"]; [r addTimer:e forMode:NSRunLoopCommonModes]; [r runMode:@"mine" beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%s ", l.UTF8String); [r runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%s\n", l.UTF8String);
    NSArray *w = @[@"b", @"a", @"C"]; printf("%s %s\n", [[w sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(id x, id y) { return [x compare:y options:1]; }] componentsJoinedByString:@""].UTF8String, [w descriptionWithLocale:nil].UTF8String ? "ok" : "");
    NSMutableString *t = [@"a-b-c" mutableCopy]; [t replaceOccurrencesOfString:@"-" withString:@"+" options:NSBackwardsSearch range:NSMakeRange(2, 3)]; printf("%s %s\n", t.UTF8String, [@"xxay" stringByReplacingOccurrencesOfString:@"x" withString:@"." options:NSAnchoredSearch range:NSMakeRange(0, 4)].UTF8String);
  }
  return 0;
}
