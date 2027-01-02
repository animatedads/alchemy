#import <Foundation/Foundation.h>
@interface D : NSObject <NSCacheDelegate>
@end
@implementation D
- (void)cache:(NSCache *)c willEvictObject:(id)o { printf("evict %s\n", [[o description] UTF8String]); }
@end
int main(void) { @autoreleasepool {
NSCache *c = [[NSCache alloc] init]; D *d = [D new]; c.delegate = d; printf("%d %d\n", c.delegate == d, c.evictsObjectsWithDiscardedContent); c.countLimit = 2; [c setObject:@"one" forKey:@"1"]; [c setObject:@"two" forKey:@"2"]; [c setObject:@"three" forKey:@"3"]; printf("%d\n", [c objectForKey:@"3"] != nil); [c removeObjectForKey:@"3"]; [c removeAllObjects]; c.evictsObjectsWithDiscardedContent = NO; printf("%d\n", c.evictsObjectsWithDiscardedContent);
NSProcessInfo *p = [NSProcessInfo processInfo]; printf("%d %d\n", [p operatingSystemName] != nil, [[p operatingSystemVersionString] length] > 0);
} return 0; }
