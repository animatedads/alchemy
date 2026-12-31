#import <Foundation/Foundation.h>
typedef struct { int a; } P;
static inline const char *who(const char *s, P *const p, int (*f)(int), char *v[], unsigned long n, ...) { puts(__PRETTY_FUNCTION__); return __func__; }
NSString *name(NSArray<NSString *> *a, id b) { puts(__PRETTY_FUNCTION__); return @"n"; }
void none(void) { puts(__PRETTY_FUNCTION__); puts(__FUNCTION__); }
P back(void) { P p = {1}; puts(__PRETTY_FUNCTION__); return p; }
@interface A : NSObject @end @implementation A + (void)c:(int)x d:(int)y { puts(__PRETTY_FUNCTION__); puts(__func__); } @end
int main(int argc, char *argv[]) { puts(__PRETTY_FUNCTION__); puts(who("", 0, 0, 0, 1)); name(nil, nil); none(); back(); [A c:1 d:2]; return 0; }
