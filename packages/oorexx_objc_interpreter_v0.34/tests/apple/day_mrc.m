#import <Foundation/Foundation.h>
@interface P : NSObject { NSString *_name; NSMutableArray *_kids; P *_up; } @property (nonatomic, retain) NSNumber *n; @property (nonatomic, assign) P *up; - (id)initWithName:(NSString *)s; + (id)p:(NSString *)s; - (void)add:(P *)k; - (NSString *)name; - (void)setName:(NSString *)s; @end
@implementation P @synthesize n = _n, up = _up;
- (id)initWithName:(NSString *)s { self = [super init]; if (self != nil) { _name = [s copy]; _kids = [[NSMutableArray alloc] init]; } return self; }
+ (id)p:(NSString *)s { return [[[self alloc] initWithName:s] autorelease]; }
- (void)add:(P *)k { k.up = self; [_kids addObject:k]; }
- (NSString *)name { return [[_name retain] autorelease]; }
- (void)setName:(NSString *)s { if (s != _name) { [_name release]; _name = [s copy]; } }
- (void)dealloc { for (P *k in _kids) k.up = nil; [_name release]; [_kids release]; self.n = nil; [super dealloc]; }
@end
int main(void) { NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
 P *a = [[P alloc] initWithName:@"root"]; for (int i = 0; i < 3; i++) { NSAutoreleasePool *in = [NSAutoreleasePool new]; P *k = [P p:[NSString stringWithFormat:@"k%d", i]]; k.n = [NSNumber numberWithInt:i]; [a add:k]; [in drain]; }
 [a setName:[NSMutableString stringWithString:@"top"]]; [a setName:[a name]]; printf("%s\n", [[a name] UTF8String]); [a release];
 NSString *s = [[NSString alloc] initWithFormat:@"%d", 5]; NSArray *l = [[NSArray alloc] initWithObjects:s, @"x", nil]; [s release]; printf("%d\n", (int)[l count]); [l release];
 [pool drain]; return 0; }
