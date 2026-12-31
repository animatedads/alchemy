#import <Foundation/Foundation.h>
#if defined(DEBUG) && DEBUG
#define DLog(fmt, ...) NSLog((@"%s [Line %d] " fmt), __PRETTY_FUNCTION__, __LINE__, ##__VA_ARGS__)
#else
#define DLog(...)
#endif
#ifndef NS_DESIGNATED_INITIALIZER
#error x
#endif
#ifndef NS_ENUM
#error y
#endif
#if !defined(MIN) || !defined(NSLocalizedString)
#error z
#endif
#define weakify(x) __weak typeof(x) weak_##x = x
#define SINGLE(c) + (instancetype)shared##c { static c *s; static dispatch_once_t o; dispatch_once(&o, ^{ s = [[self alloc] init]; }); return s; }
@interface Mgr : NSObject @end @implementation Mgr SINGLE(Mgr) @end
int main(void) { DLog(@"a %d", 1); Mgr *m = [Mgr sharedMgr]; weakify(m); printf("%d %d %d\n", weak_m == [Mgr sharedMgr], MIN(2, 3), MAX(4, ABS(-9)));
return 0; }
