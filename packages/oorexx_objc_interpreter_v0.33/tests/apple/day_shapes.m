#import <Foundation/Foundation.h>
@interface Shape : NSObject { @protected double _s; } + (NSMutableDictionary *)reg; - (double)area; - (NSComparisonResult)compare:(Shape *)o; @end
@implementation Shape static int live = 0;
+ (void)initialize { if (self == [Shape class]) printf("init\n"); } + (NSMutableDictionary *)reg { static NSMutableDictionary *r = nil; if (r == nil) r = [[NSMutableDictionary alloc] init]; return r; }
- (id)initWithSize:(double)s { self = [super init]; if (!self) return nil; _s = s; live++; return self; } - (double)area { [self doesNotRecognizeSelector:_cmd]; return 0; }
- (NSComparisonResult)compare:(Shape *)o { return [@([self area]) compare:@([o area])]; } - (void)dealloc { live--; [super dealloc]; } - (NSString *)description { return [NSString stringWithFormat:@"%@(%g)", [self class], [self area]]; } @end
@interface Sq : Shape @end @implementation Sq - (double)area { return _s * _s; } @end @interface Ci : Shape @end @implementation Ci - (double)area { return M_PI * _s * _s; } @end
@interface St : NSObject { id *_b; NSUInteger _n, _c; } - (void)push:(id)x; - (id)pop; @end
@implementation St - (void)push:(id)x { if (_n == _c) { _c = _c ? _c * 2 : 2; _b = realloc(_b, _c * sizeof(id)); } _b[_n++] = [x retain]; } - (id)pop { if (_n == 0) return nil; return [_b[--_n] autorelease]; } - (void)dealloc { while (_n) [_b[--_n] release]; free(_b); [super dealloc]; } @end
int main(int argc, char *argv[]) { NSAutoreleasePool *p = [NSAutoreleasePool new];
 NSMutableArray *l = [NSMutableArray array]; const char *names[] = {"Sq", "Ci", "Sq"}; double sz[] = {2, 1, 1.5}; for (int i = 0; i < 3; i++) { Class c = NSClassFromString([NSString stringWithUTF8String:names[i]]); Shape *s = [[c alloc] initWithSize:sz[i]]; [l addObject:s]; [s release]; }
 [l sortUsingSelector:@selector(compare:)]; NSLog(@"%@", l); @try { Shape *s = [[[Shape alloc] initWithSize:1] autorelease]; [s area]; } @catch (NSException *e) { printf("%s\n", [[e name] UTF8String]); }
 [[Shape reg] setObject:[l objectAtIndex:0] forKey:@"min"]; printf("%d %d\n", live, (int)[[[Shape reg] objectForKey:@"min"] retainCount] >= 2); [[Shape reg] removeAllObjects];
 St *st = [[St alloc] init]; for (int i = 0; i < 5; i++) [st push:[NSNumber numberWithInt:i]]; printf("%d ", [[st pop] intValue]); printf("%d\n", [[st pop] intValue]); [st release];
 NSEnumerator *e = [l reverseObjectEnumerator]; Shape *s; while ((s = [e nextObject]) != nil) printf("%.2f ", [s area]); printf("\n"); int (^add)(int) = [^(int x) { return x + argc; } copy]; printf("%d\n", add(1)); [add release];
 [p release]; printf("%d\n", live); return 0; }
