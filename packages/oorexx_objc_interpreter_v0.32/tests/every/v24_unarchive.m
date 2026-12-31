// -fno-objc-arc
#import <Foundation/Foundation.h>
@interface S : NSObject <NSCoding> { NSString *name; } @end
@implementation S
- (id)initWithName:(NSString *)n { if (self = [super init]) name = [n retain]; return self; }
- (void)dealloc { printf("gone %s\n", [name UTF8String]); [name release]; [super dealloc]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:name forKey:@"name"]; }
- (id)initWithCoder:(NSCoder *)c { return [self initWithName:[c decodeObjectForKey:@"name"]]; }
@end
@interface P : S { NSArray *q; } @end
@implementation P
- (void)encodeWithCoder:(NSCoder *)c { [super encodeWithCoder:c]; [c encodeObject:[NSArray arrayWithObject:@"z"] forKey:@"p"]; }
- (id)initWithCoder:(NSCoder *)c { NSArray *a = [c decodeObjectForKey:@"p"]; if (self = [super initWithCoder:c]) { printf("%d\n", (int)[a count]); } return self; }
@end
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; NSMutableArray *s = [NSMutableArray array]; int i; for (i = 0; i < 3; i++) [s addObject:[[[P alloc] initWithName:[NSString stringWithFormat:@"%d", i]] autorelease]];
NSData *z = [NSKeyedArchiver archivedDataWithRootObject:s]; NSArray *b = [NSKeyedUnarchiver unarchiveObjectWithData:z];
printf("%d\n", (int)[b count]);

[pool release]; puts("end"); return 0; }
