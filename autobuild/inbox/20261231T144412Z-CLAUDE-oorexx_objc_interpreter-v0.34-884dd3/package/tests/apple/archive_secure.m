#import <Foundation/Foundation.h>
@interface P : NSObject <NSSecureCoding> @property (copy) NSString *name; @property NSURL *site; @property NSArray *list; @end
@implementation P
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.name forKey:@"name"]; [c encodeObject:self.site forKey:@"site"]; [c encodeObject:self.list forKey:@"list"]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super init])) { _name = [c decodeObjectOfClass:[NSString class] forKey:@"name"]; _site = [c decodeObjectOfClass:[NSURL class] forKey:@"site"]; _list = [c decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSNumber class], nil] forKey:@"list"]; } return self; }
@end
@interface Q : P @end
@implementation Q @end
@interface U : NSObject <NSCoding> @end
@implementation U - (void)encodeWithCoder:(NSCoder *)c { } - (instancetype)initWithCoder:(NSCoder *)c { return [super init]; } @end
int main(void) { @autoreleasepool {
  P *p = [P new]; p.name = @"n"; p.site = [NSURL URLWithString:@"http://a/"]; p.list = @[@1, @2]; NSError *e = nil;
  NSData *d = [NSKeyedArchiver archivedDataWithRootObject:p requiringSecureCoding:YES error:&e]; P *r = [NSKeyedUnarchiver unarchivedObjectOfClass:[P class] fromData:d error:&e]; printf("%s %s %lu %d\n", r.name.UTF8String, r.site.absoluteString.UTF8String, (unsigned long)r.list.count, e == nil);
  p.list = @[@1, [NSUUID UUID]]; d = [NSKeyedArchiver archivedDataWithRootObject:p requiringSecureCoding:YES error:&e]; r = [NSKeyedUnarchiver unarchivedObjectOfClass:[P class] fromData:d error:&e]; printf("%d %ld\n", r == nil, (long)e.code); e = nil;
  r = [NSKeyedUnarchiver unarchiveObjectWithData:d]; printf("%lu\n", (unsigned long)r.list.count);
  d = [NSKeyedArchiver archivedDataWithRootObject:@[p] requiringSecureCoding:YES error:&e]; id a = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSArray class] fromData:d error:&e]; printf("%d %ld\n", a == nil, (long)e.code); e = nil;
  p.list = nil; d = [NSKeyedArchiver archivedDataWithRootObject:@[p] requiringSecureCoding:YES error:&e]; a = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [P class], nil] fromData:d error:&e]; printf("%s %d\n", [[a firstObject] name].UTF8String, e == nil);
  d = [NSKeyedArchiver archivedDataWithRootObject:@[[U new]] requiringSecureCoding:YES error:&e]; printf("%d %d\n", d == nil, e != nil); e = nil;
  NSKeyedArchiver *k = [[NSKeyedArchiver alloc] initRequiringSecureCoding:NO]; [k setClassName:@"Q" forClass:[P class]]; [k encodeObject:p forKey:NSKeyedArchiveRootObjectKey]; [k finishEncoding]; printf("%s\n", NSStringFromClass([[NSKeyedUnarchiver unarchiveObjectWithData:k.encodedData] class]).UTF8String);
  [NSKeyedArchiver setClassName:@"Old" forClass:[P class]]; d = [NSKeyedArchiver archivedDataWithRootObject:p]; @try { [NSKeyedUnarchiver unarchiveObjectWithData:d]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); } [NSKeyedUnarchiver setClass:[Q class] forClassName:@"Old"]; printf("%s\n", NSStringFromClass([[NSKeyedUnarchiver unarchiveObjectWithData:d] class]).UTF8String);
} return 0; }
