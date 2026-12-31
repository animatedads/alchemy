#import <Foundation/Foundation.h>
@interface M : NSObject @property (nonatomic) int v; @property (nonatomic, strong) NSMutableArray *l; @end @implementation M @end
@interface W : NSObject @property (nonatomic, strong) M *m; @property (nonatomic, strong) NSTimer *t; @property (nonatomic, strong) id tok; @property int hits; @end
static void *Ctx = &Ctx; static NSString *const Note = @"Note";
@implementation W
- (instancetype)initWithM:(M *)m { if (self = [super init]) { _m = m; [_m addObserver:self forKeyPath:@"v" options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld context:Ctx]; [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(got:) name:Note object:nil]; __weak W *w = self; _tok = [[NSNotificationCenter defaultCenter] addObserverForName:Note object:nil queue:nil usingBlock:^(NSNotification *n) { w.hits++; }]; } return self; }
- (void)got:(NSNotification *)n { self.hits += [n.userInfo[@"by"] intValue]; }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { if (x == Ctx) printf("%d>%d\n", [c[NSKeyValueChangeOldKey] intValue], [c[NSKeyValueChangeNewKey] intValue]); else [super observeValueForKeyPath:k ofObject:o change:c context:x]; }
- (void)tick:(NSTimer *)t { if (++_hits > 5) { [t invalidate]; self.t = nil; } }
- (void)dealloc { [_m removeObserver:self forKeyPath:@"v" context:Ctx]; [[NSNotificationCenter defaultCenter] removeObserver:self]; [[NSNotificationCenter defaultCenter] removeObserver:_tok]; printf("gone\n"); }
@end
int main(void) { @autoreleasepool { M *m = [M new]; m.l = [NSMutableArray new]; @autoreleasepool { W *w = [[W alloc] initWithM:m]; m.v = 3; m.v++; [[NSNotificationCenter defaultCenter] postNotificationName:Note object:nil userInfo:@{@"by": @2}]; w.t = [NSTimer scheduledTimerWithTimeInterval:0.01 target:w selector:@selector(tick:) userInfo:nil repeats:YES]; while (w.t && [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:1]]); printf("%d\n", w.hits); }
 [[m mutableArrayValueForKey:@"l"] addObject:@1]; NSDate *s = [NSDate date]; NSTimeInterval d = -[s timeIntervalSinceNow]; printf("%d\n", d >= 0);
 NSError *e; NSString *p = [NSTemporaryDirectory() stringByAppendingPathComponent:@"q.txt"]; if (![@"héllo\n" writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:&e]) NSLog(@"%@", e); NSString *r = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:&e]; for (NSString *ln in [r componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) if (ln.length) printf("%s\n", ln.UTF8String); [[NSFileManager defaultManager] removeItemAtPath:p error:NULL];
 @try { [@[] objectAtIndex:1]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); } @finally { printf("f\n"); }
 NSNumberFormatter *f = [NSNumberFormatter new]; f.numberStyle = NSNumberFormatterDecimalStyle; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; printf("%s\n", [f stringFromNumber:@1234567.891].UTF8String);
 } return 0; }
