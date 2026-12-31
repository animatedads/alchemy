#import <Foundation/Foundation.h>
@interface L : NSObject <NSStreamDelegate> { NSMutableData *got; } @property BOOL over; @end
@implementation L
- (void)stream:(NSStream *)s handleEvent:(NSStreamEvent)e {
 switch (e) {
  case NSStreamEventOpenCompleted: printf("open\n"); got = [NSMutableData new]; break;
  case NSStreamEventHasBytesAvailable: { uint8_t b[4]; NSInteger n = [(NSInputStream *)s read:b maxLength:4]; if (n > 0) [got appendBytes:b length:n]; printf("read %ld\n", (long)n); break; }
  case NSStreamEventEndEncountered: printf("end %s\n", [[NSString alloc] initWithData:got encoding:NSUTF8StringEncoding].UTF8String); [s close]; [s removeFromRunLoop:[NSRunLoop currentRunLoop] forMode:NSDefaultRunLoopMode]; self.over = YES; break;
  default: printf("event %lu\n", (unsigned long)e);
 } }
@end
int main(void) { @autoreleasepool {
 NSOutputStream *o = [NSOutputStream outputStreamToMemory]; printf("%lu\n", (unsigned long)o.streamStatus); [o open]; printf("%lu %d\n", (unsigned long)o.streamStatus, o.hasSpaceAvailable);
 const char *t = "hello stream"; printf("%ld\n", (long)[o write:(const uint8_t *)t maxLength:12]); [o close]; NSData *d = [o propertyForKey:NSStreamDataWrittenToMemoryStreamKey]; printf("%lu %lu\n", (unsigned long)d.length, (unsigned long)o.streamStatus);
 NSInputStream *i = [NSInputStream inputStreamWithData:d]; [i open]; uint8_t b[8]; NSInteger n; while ((n = [i read:b maxLength:sizeof b]) > 0) printf("%ld %.*s\n", (long)n, (int)n, (char *)b); printf("%ld %d\n", (long)n, i.hasBytesAvailable); [i close];
 L *l = [L new]; i = [NSInputStream inputStreamWithData:[@"abcdefghij" dataUsingEncoding:NSUTF8StringEncoding]]; i.delegate = l; [i scheduleInRunLoop:[NSRunLoop currentRunLoop] forMode:NSDefaultRunLoopMode]; [i open];
 while (!l.over) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:1]];
 NSOutputStream *f = [NSOutputStream outputStreamToFileAtPath:@"/tmp/rexxmas_s.txt" append:NO]; [f open]; [f write:(const uint8_t *)"one" maxLength:3]; [f close]; f = [NSOutputStream outputStreamToFileAtPath:@"/tmp/rexxmas_s.txt" append:YES]; [f open]; [f write:(const uint8_t *)"two" maxLength:3]; [f close];
 printf("%s\n", [NSString stringWithContentsOfFile:@"/tmp/rexxmas_s.txt" encoding:NSUTF8StringEncoding error:NULL].UTF8String);
 i = [NSInputStream inputStreamWithFileAtPath:@"/tmp/nowhere/x"]; [i open]; printf("%lu %d\n", (unsigned long)i.streamStatus, i.streamError != nil);
} return 0; }
