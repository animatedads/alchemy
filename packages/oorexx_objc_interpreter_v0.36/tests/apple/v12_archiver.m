#import <Foundation/Foundation.h>
@interface P : NSObject <NSSecureCoding> @property (copy) NSString *name; @property int age; @property (strong) P *mate; @end
@implementation P
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.name forKey:@"name"]; [c encodeInt:self.age forKey:@"age"]; [c encodeObject:self.mate forKey:@"mate"]; }
- (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) { self.name = [c decodeObjectOfClass:[NSString class] forKey:@"name"]; self.age = [c decodeIntForKey:@"age"]; self.mate = [c decodeObjectOfClass:[P class] forKey:@"mate"]; } return self; }
@end
int main(void) { @autoreleasepool {
 P *a = [P new]; a.name = @"Ann"; a.age = 40; P *b = [P new]; b.name = @"Bob"; b.age = 41; a.mate = b;
 NSKeyedArchiver *k = [[NSKeyedArchiver alloc] initRequiringSecureCoding:YES];
 [k encodeObject:a forKey:@"a"]; [k encodeObject:b forKey:@"b"]; [k encodeInteger:7 forKey:@"n"]; [k finishEncoding]; NSData *d = k.encodedData;
 NSError *e = nil; NSKeyedUnarchiver *u = [[NSKeyedUnarchiver alloc] initForReadingFromData:d error:&e];
 P *x = [u decodeObjectOfClass:[P class] forKey:@"a"], *y = [u decodeObjectOfClass:[P class] forKey:@"b"]; NSInteger n = [u decodeIntegerForKey:@"n"]; [u finishDecoding];
 printf("%s %d %s %d %ld %d\n", x.name.UTF8String, x.age, y.name.UTF8String, x.mate == y, (long)n, e == nil);
 NSMutableData *md = [NSMutableData data]; k = [[NSKeyedArchiver alloc] initForWritingWithMutableData:md]; [k encodeObject:@[@1, @"two"] forKey:NSKeyedArchiveRootObjectKey]; [k finishEncoding];
 NSArray *r = [NSKeyedUnarchiver unarchiveObjectWithData:md]; printf("%lu %s\n", (unsigned long)r.count, [r[1] UTF8String]);
 u = [[NSKeyedUnarchiver alloc] initForReadingWithData:[NSKeyedArchiver archivedDataWithRootObject:@"root"]]; printf("%s %d\n", [[u decodeObjectForKey:@"root"] UTF8String], [u containsValueForKey:@"other"]); [u finishDecoding];
 u = [[NSKeyedUnarchiver alloc] initForReadingFromData:[NSData data] error:&e]; printf("%d %d\n", u == nil, e != nil);
} return 0; }
