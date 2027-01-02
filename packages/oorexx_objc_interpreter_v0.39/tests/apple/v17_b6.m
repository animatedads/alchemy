#import <Foundation/Foundation.h>
/* a machine with states, timers on a run loop, a small protocol of messages, files, user defaults, process info */
typedef NS_ENUM(int, State) { Idle, Busy, Failed, StateCount };
static NSString *nameOf(State s) { static NSString *const n[StateCount] = {[Idle] = @"idle", [Busy] = @"busy", [Failed] = @"failed"}; return n[s]; }
@class Machine; @protocol MachineDelegate <NSObject> @optional - (BOOL)machine:(Machine *)m mayGoFrom:(State)a to:(State)b; - (void)machineDidStop:(Machine *)m; @end
@interface Machine : NSObject @property (nonatomic, readonly) State state; @property (nonatomic, weak) id<MachineDelegate> delegate; @property (nonatomic, copy) void (^changed)(State, State); - (BOOL)go:(State)s; - (void)start; @end
@implementation Machine { int _ticks; NSTimer *_timer; }
- (BOOL)go:(State)s { State a = _state; if ([self.delegate respondsToSelector:@selector(machine:mayGoFrom:to:)] && ![self.delegate machine:self mayGoFrom:a to:s]) return NO; [self willChangeValueForKey:@"state"]; _state = s; [self didChangeValueForKey:@"state"]; if (self.changed) self.changed(a, s); return YES; }
- (void)tick:(NSTimer *)t { _ticks++; printf("tick %d %s\n", _ticks, [t.userInfo UTF8String]); if (_ticks == 3) { [t invalidate]; _timer = nil; [self go:Idle]; if ([self.delegate respondsToSelector:@selector(machineDidStop:)]) [self.delegate machineDidStop:self]; } }
- (void)start { if ([self go:Busy]) _timer = [NSTimer scheduledTimerWithTimeInterval:0.01 target:self selector:@selector(tick:) userInfo:@"t" repeats:YES]; }
@end
@interface Boss : NSObject <MachineDelegate> { @public BOOL over; } @end
@implementation Boss - (BOOL)machine:(Machine *)m mayGoFrom:(State)a to:(State)b { return a != b; } - (void)machineDidStop:(Machine *)m { over = YES; } @end
int main(void) {
  @autoreleasepool {
    Machine *m = [Machine new]; Boss *b = [Boss new]; m.delegate = b; NSMutableArray *seen = [NSMutableArray new]; m.changed = ^(State x, State y) { [seen addObject:[NSString stringWithFormat:@"%@>%@", nameOf(x), nameOf(y)]]; };
    printf("%d\n", [m go:Idle]); [m start]; NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:2]; while (!b->over && [limit timeIntervalSinceNow] > 0) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%s %s\n", [seen componentsJoinedByString:@" "].UTF8String, nameOf(m.state).UTF8String);
    NSFileManager *fm = [NSFileManager defaultManager]; NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"rexxmas_b6"]; NSError *e = nil; [fm removeItemAtPath:dir error:NULL];
    printf("%d\n", [fm createDirectoryAtPath:[dir stringByAppendingPathComponent:@"in/side"] withIntermediateDirectories:YES attributes:nil error:&e]);
    for (int i = 0; i < 3; i++) [[NSString stringWithFormat:@"file %d\n", i] writeToFile:[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"f%d.txt", 2 - i]] atomically:YES encoding:NSUTF8StringEncoding error:&e];
    printf("%s\n", [[[fm contentsOfDirectoryAtPath:dir error:&e] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@" "].UTF8String);
    NSString *f1 = [dir stringByAppendingPathComponent:@"f1.txt"], *g = [[f1 stringByDeletingPathExtension] stringByAppendingPathExtension:@"bak"]; [fm copyItemAtPath:f1 toPath:g error:&e]; [fm moveItemAtPath:f1 toPath:[dir stringByAppendingPathComponent:@"in/f1"] error:&e]; printf("%d %d %s %llu\n", [fm fileExistsAtPath:f1], [fm fileExistsAtPath:g], g.lastPathComponent.UTF8String, [[fm attributesOfItemAtPath:g error:NULL] fileSize]);
    NSFileHandle *h = [NSFileHandle fileHandleForUpdatingAtPath:g]; [h seekToEndOfFile]; [h writeData:[@"more" dataUsingEncoding:NSUTF8StringEncoding]]; [h seekToFileOffset:5]; printf("%s\n", [[[NSString alloc] initWithData:[h readDataToEndOfFile] encoding:NSUTF8StringEncoding] stringByReplacingOccurrencesOfString:@"\n" withString:@"/"].UTF8String); [h closeFile];
    int n = 0; for (NSString *p in [fm enumeratorAtPath:dir]) n += p.length > 0; BOOL isDir = NO; printf("%d %d %d\n", n, [fm fileExistsAtPath:dir isDirectory:&isDir], isDir); printf("%d", [fm removeItemAtPath:dir error:&e]); if (![NSString stringWithContentsOfFile:g encoding:NSUTF8StringEncoding error:&e]) printf(" %s %ld\n", e.domain.UTF8String, (long)e.code);
    NSUserDefaults *u = [NSUserDefaults standardUserDefaults]; [u registerDefaults:@{@"n": @4, @"s": @"x"}]; [u setInteger:9 forKey:@"n"]; printf("%ld %s", (long)[u integerForKey:@"n"], [u stringForKey:@"s"].UTF8String); [u removeObjectForKey:@"n"]; printf(" %ld %d\n", (long)[u integerForKey:@"n"], [u boolForKey:@"zz"]);
  }
  return 0;
}
