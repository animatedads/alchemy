#import <Foundation/Foundation.h>
#include <math.h>
#ifndef __APPLE__
#define nullable
#endif
#import <objc/runtime.h>
#import <objc/message.h>
// JSON <-> model mapping through the runtime, as many in-house frameworks do it
@protocol JMIgnore @end
@interface JMModel : NSObject <NSCopying>
+ (instancetype)modelWithJSON:(id)json;
+ (NSDictionary<NSString *, NSString *> *)keyMap;
- (NSDictionary *)toDictionary;
@end
@interface JMPropertyInfo : NSObject
@property (nonatomic, copy) NSString *name, *type;
@property (nonatomic) Class cls, itemClass;
@property (nonatomic) SEL setter;
@property (nonatomic) BOOL readonly;
@end
@implementation JMPropertyInfo @end
static const void *kCacheKey = &kCacheKey;
@implementation JMModel
+ (NSDictionary *)keyMap { return @{}; }
+ (NSArray<JMPropertyInfo *> *)properties {
    NSArray *cached = objc_getAssociatedObject(self, kCacheKey);
    if (cached) return cached;
    NSMutableArray *list = [NSMutableArray array];
    for (Class c = self; c != [JMModel class]; c = class_getSuperclass(c)) {
        unsigned int n = 0;
        objc_property_t *props = class_copyPropertyList(c, &n);
        for (unsigned int i = 0; i < n; i++) {
            JMPropertyInfo *info = [JMPropertyInfo new];
            info.name = @(property_getName(props[i]));
            char *t = property_copyAttributeValue(props[i], "T");
            info.type = @(t); free(t);
            if ([info.type hasPrefix:@"@\""]) {
                NSString *s = [info.type substringWithRange:NSMakeRange(2, info.type.length - 3)];
                NSRange r = [s rangeOfString:@"<"];
                if (r.location != NSNotFound) {
                    NSString *p = [[s substringFromIndex:r.location + 1] stringByReplacingOccurrencesOfString:@">" withString:@""];
                    info.itemClass = NSClassFromString(p);
                    s = [s substringToIndex:r.location];
                }
                info.cls = NSClassFromString(s);
            }
            char *ro = property_copyAttributeValue(props[i], "R");
            info.readonly = ro != NULL; free(ro);
            info.setter = NSSelectorFromString([NSString stringWithFormat:@"set%@%@:", [[info.name substringToIndex:1] uppercaseString], [info.name substringFromIndex:1]]);
            [list addObject:info];
        }
        free(props);
    }
    [list sortUsingDescriptors:@[ [NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES] ]];
    objc_setAssociatedObject(self, kCacheKey, list, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return list;
}
+ (instancetype)modelWithJSON:(id)json {
    if ([json isKindOfClass:[NSString class]]) json = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    JMModel *m = [[self alloc] init];
    NSDictionary *map = [self keyMap];
    for (JMPropertyInfo *p in [self properties]) {
        if (p.readonly) continue;
        id v = [json valueForKeyPath:map[p.name] ?: p.name];
        if (!v || v == NSNull.null) continue;
        if (p.itemClass && [v isKindOfClass:[NSArray class]]) {
            NSMutableArray *a = [NSMutableArray arrayWithCapacity:[v count]];
            for (id x in v) [a addObject:[p.itemClass modelWithJSON:x]];
            v = a;
        } else if ([p.cls isSubclassOfClass:[JMModel class]]) v = [p.cls modelWithJSON:v];
        else if (p.cls == [NSURL class]) v = [NSURL URLWithString:v];
        else if (p.cls && ![v isKindOfClass:p.cls]) { if (p.cls == [NSString class]) v = [v description]; else { printf("type of %s\n", p.name.UTF8String); continue; } }
        if (p.cls) ((void (*)(id, SEL, id))objc_msgSend)(m, p.setter, v);
        else [m setValue:v forKey:p.name];
    }
    return m;
}
- (NSDictionary *)toDictionary {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    for (JMPropertyInfo *p in [[self class] properties]) {
        id v = [self valueForKey:p.name];
        if ([v isKindOfClass:[NSArray class]] && p.itemClass) v = [v valueForKey:@"toDictionary"];
        else if ([v isKindOfClass:[JMModel class]]) v = [v toDictionary];
        else if ([v isKindOfClass:[NSURL class]]) v = [v absoluteString];
        if (v) d[p.name] = v;
    }
    return d;
}
- (id)copyWithZone:(NSZone *)z { return [[self class] modelWithJSON:[self toDictionary]]; }
- (BOOL)isEqual:(id)o { return [o isMemberOfClass:[self class]] && [[self toDictionary] isEqual:[o toDictionary]]; }
- (NSUInteger)hash { return [[self toDictionary] hash]; }
@end
@protocol Tag @end
@interface Tag : JMModel @property (nonatomic, copy) NSString *label; @property (nonatomic) NSInteger weight; @end
@implementation Tag @end
@interface Author : JMModel @property (nonatomic, copy) NSString *name; @property (nonatomic, strong) NSURL *site; @end
@implementation Author @end
@interface Post : JMModel
@property (nonatomic, copy) NSString *title; @property (nonatomic, strong) Author *author; @property (nonatomic, copy) NSArray<Tag> *tags;
@property (nonatomic) double score; @property (nonatomic, getter=isPublished) BOOL published; @property (nonatomic) unsigned long long views; @property (nonatomic, readonly) NSUInteger tagCount; @property (nonatomic, strong) NSNumber *rank;
@end
@implementation Post
+ (NSDictionary *)keyMap { return @{ @"views" : @"stats.views", @"title" : @"headline" }; }
- (NSUInteger)tagCount { return self.tags.count; }
@end
int main(void) { @autoreleasepool {
    Post *p = [Post modelWithJSON:@"{\"headline\":\"Hello\",\"author\":{\"name\":\"Ann\",\"site\":\"http://example.com/a\"},\"tags\":[{\"label\":\"x\",\"weight\":2},{\"label\":7}],\"score\":4.5,\"published\":true,\"stats\":{\"views\":12345678901},\"rank\":\"oops\"}"];
    printf("%s by %s <%s>, %lu tags, %.1f, %d, %llu %d\n", p.title.UTF8String, p.author.name.UTF8String, p.author.site.host.UTF8String, (unsigned long)p.tagCount, p.score, p.isPublished, p.views, p.rank == nil);
    NSData *d = [NSJSONSerialization dataWithJSONObject:[p.author toDictionary] options:NSJSONWritingSortedKeys error:NULL];
    printf("%s\n", [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding].UTF8String);
    for (JMPropertyInfo *i in [Post properties]) printf("%s %s%s\n", i.name.UTF8String, i.type.UTF8String, i.readonly ? " ro" : "");
    Author *c = [p.author copy]; printf("%d %d %d\n", c != p.author, [c isEqual:p.author], [[NSSet setWithObjects:c, p.author, nil] count] == 1);
    printf("%s\n", [[[p.tags valueForKey:@"label"] componentsJoinedByString:@","] UTF8String]);
} return 0; }
