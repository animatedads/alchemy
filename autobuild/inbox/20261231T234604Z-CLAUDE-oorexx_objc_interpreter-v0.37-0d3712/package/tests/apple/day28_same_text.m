#import <Foundation/Foundation.h>
static NSString *const a = @"key"; static NSString *b = @"key"; @protocol P; typedef NSObject<P> *R; @protocol P <NSObject> - (int)f; @end typedef id<P> I;
@interface A : NSObject <P> @end @implementation A - (int)f { return 3; } + (NSString *)key { return @"key"; } @end
int main(void) { @autoreleasepool { NSMutableString *m = [NSMutableString stringWithString:@"key"]; printf("%d %d %d %d %d\n", a == b, a == [A key], a == (id)m, [a isEqual:m], a == [a copy]); R r = [A new]; I i = r; NSArray<R> *l = @[ r ]; printf("%d %d %d\n", [r f], [i f], [l[0] f]); } return 0; }
