#import <Foundation/Foundation.h>
// a log that is written through a handle, read by a stream, and tells of itself: written before trying it
@interface Log : NSObject <NSStreamDelegate> { NSMutableData *_left; NSUInteger _lines; } @property (copy) void (^each)(NSString *, NSUInteger); @property (getter=isDone) BOOL done; @property (strong) NSInputStream *in; - (void)follow:(NSString *)path; @end
@implementation Log
- (void)follow:(NSString *)path { _left = [NSMutableData data]; self.in = [[NSInputStream alloc] initWithFileAtPath:path]; self.in.delegate = self; [self.in scheduleInRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes]; [self.in open]; }
- (void)cutLines { NSData *nl = [@"\n" dataUsingEncoding:NSUTF8StringEncoding]; NSRange r; while ((r = [_left rangeOfData:nl options:0 range:NSMakeRange(0, _left.length)]).location != NSNotFound) { NSString *s = [[NSString alloc] initWithData:[_left subdataWithRange:NSMakeRange(0, r.location)] encoding:NSUTF8StringEncoding]; [_left replaceBytesInRange:NSMakeRange(0, NSMaxRange(r)) withBytes:NULL length:0]; if (self.each) self.each(s, ++_lines); } }
- (void)stream:(NSStream *)s handleEvent:(NSStreamEvent)e {
  if (e & NSStreamEventHasBytesAvailable) { uint8_t buf[7]; NSInteger n = [self.in read:buf maxLength:sizeof(buf)]; if (n > 0) { [_left appendBytes:buf length:(NSUInteger)n]; [self cutLines]; } }
  else if (e & (NSStreamEventEndEncountered | NSStreamEventErrorOccurred)) { [self.in close]; [self.in removeFromRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes]; if (e == NSStreamEventErrorOccurred) printf("error %s\n", s.streamError.domain.UTF8String); self.done = YES; }
}
@end
int main(void) { @autoreleasepool {
  NSString *p = [NSTemporaryDirectory() stringByAppendingPathComponent:@"rexxmas.log"]; NSFileManager *fm = NSFileManager.defaultManager; [fm createFileAtPath:p contents:nil attributes:nil];
  NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath:p]; for (int i = 1; i <= 4; i++) [h writeData:[[NSString stringWithFormat:@"line %d of the log\n", i * i] dataUsingEncoding:NSUTF8StringEncoding]]; printf("%llu\n", h.offsetInFile); [h closeFile];
  @try { [h writeData:[NSData data]]; printf("no\n"); } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
  Log *l = [Log new]; NSMutableArray *got = [NSMutableArray array]; l.each = ^(NSString *s, NSUInteger n) { [got addObject:[NSString stringWithFormat:@"%lu:%@", (unsigned long)n, s]]; }; [l follow:p];
  while (!l.done && [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:2]]); printf("%s\n", [got componentsJoinedByString:@"\n"].UTF8String);
  Log *m = [Log new]; [m follow:@"/tmp/not/there"]; NSDate *end = [NSDate dateWithTimeIntervalSinceNow:1]; while (!m.done && end.timeIntervalSinceNow > 0) [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:end];
  NSDictionary *a = [fm attributesOfItemAtPath:p error:NULL]; printf("%llu\n", a.fileSize); [fm removeItemAtPath:p error:NULL];
} return 0; }
