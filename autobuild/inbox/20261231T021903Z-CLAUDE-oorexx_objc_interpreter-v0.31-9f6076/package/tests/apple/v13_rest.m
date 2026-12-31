#import <Foundation/Foundation.h>
@interface W : NSObject @end
@implementation W
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("%s %g\n", k.UTF8String, [[o valueForKeyPath:k] doubleValue]); }
- (void)hear:(NSNotification *)n { printf("heard %s\n", n.name.UTF8String); }
@end
int main(void) { @autoreleasepool { W *w = [W new];
 NSProgress *p = [NSProgress progressWithTotalUnitCount:4]; [p addObserver:w forKeyPath:@"fractionCompleted" options:0 context:NULL]; p.completedUnitCount = 1; 
 NSProgress *c = [NSProgress discreteProgressWithTotalUnitCount:10]; [p addChild:c withPendingUnitCount:2]; c.completedUnitCount = 5; printf("%g %d\n", p.fractionCompleted, p.isFinished); c.completedUnitCount = 10; printf("%lld\n", p.completedUnitCount); p.completedUnitCount = 4; printf("%d\n", p.isFinished); [p removeObserver:w forKeyPath:@"fractionCompleted"];
 [p becomeCurrentWithPendingUnitCount:0]; printf("%d\n", [NSProgress currentProgress] == p); [p resignCurrent]; [p cancel]; printf("%d\n", p.isCancelled);
 NSDateInterval *a = [[NSDateInterval alloc] initWithStartDate:[NSDate dateWithTimeIntervalSince1970:1000] duration:500], *b = [[NSDateInterval alloc] initWithStartDate:[NSDate dateWithTimeIntervalSince1970:1200] duration:500];
 printf("%g %d %ld %g %d\n", a.duration, [a intersectsDateInterval:b], (long)[a compare:b], [a intersectionWithDateInterval:b].duration, [a containsDate:b.endDate]);
 NSNotificationCenter *n = [NSNotificationCenter defaultCenter]; [n addObserver:w selector:@selector(hear:) name:nil object:nil]; NSNotificationQueue *q = [NSNotificationQueue defaultQueue];
 [q enqueueNotification:[NSNotification notificationWithName:@"idle" object:nil] postingStyle:NSPostWhenIdle]; [q enqueueNotification:[NSNotification notificationWithName:@"soon" object:nil] postingStyle:NSPostASAP]; [q enqueueNotification:[NSNotification notificationWithName:@"soon" object:nil] postingStyle:NSPostASAP]; [q enqueueNotification:[NSNotification notificationWithName:@"now" object:nil] postingStyle:NSPostNow]; printf("queued\n");
 [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; [n removeObserver:w];
 NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"http://example.com/a"]]; r.HTTPMethod = @"POST"; [r setValue:@"text/plain" forHTTPHeaderField:@"Content-Type"]; [r addValue:@"a" forHTTPHeaderField:@"X-One"]; [r addValue:@"b" forHTTPHeaderField:@"X-One"]; r.HTTPBody = [@"hi" dataUsingEncoding:4];
 NSURLRequest *s = [r copy]; r.HTTPMethod = @"PUT"; printf("%s %s %s %lu %g %s\n", s.HTTPMethod.UTF8String, [s valueForHTTPHeaderField:@"content-type"].UTF8String, [s valueForHTTPHeaderField:@"X-One"].UTF8String, (unsigned long)s.HTTPBody.length, s.timeoutInterval, s.URL.absoluteString.UTF8String);
 [@"hello" writeToFile:@"/tmp/rexxmas_h.txt" atomically:YES encoding:4 error:NULL]; NSFileHandle *h = [NSFileHandle fileHandleForUpdatingAtPath:@"/tmp/rexxmas_h.txt"]; [h seekToEndOfFile]; [h writeData:[@" world" dataUsingEncoding:4]]; [h seekToFileOffset:4]; printf("%s %llu\n", [[NSString alloc] initWithData:[h readDataOfLength:4] encoding:4].UTF8String, h.offsetInFile); [h truncateFileAtOffset:5]; [h closeFile]; printf("%s\n", [NSString stringWithContentsOfFile:@"/tmp/rexxmas_h.txt" encoding:4 error:NULL].UTF8String);
 printf("%d %d\n", [NSFileHandle fileHandleForReadingAtPath:@"/tmp/nowhere/q"] == nil, [NSOperationQueue currentQueue] == [NSOperationQueue mainQueue]);
} return 0; }
