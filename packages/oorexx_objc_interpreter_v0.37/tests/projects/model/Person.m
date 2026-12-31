#import "Person.h"
NSString *const ModelErrorDomain = @"model";
@implementation Address
- (instancetype)initWithJSON:(NSDictionary *)d error:(NSError **)e { if (!(self = [super init])) return nil; if (!(_city = [ModelNeed(d, @"city", [NSString class], e) copy])) return nil; return self; }
- (NSDictionary *)json { return @{@"city": self.city}; }
@end
@implementation Person
- (instancetype)initWithJSON:(NSDictionary *)d error:(NSError **)e {
  if (!(self = [super init])) return nil;
  NSNumber *a = ModelNeed(d, @"age", [NSNumber class], e); if (!a) return nil; self.age = a.integerValue;
  if (!(self.name = ModelNeed(d, @"name", [NSString class], e))) return nil;
  if (d[@"address"]) { self.address = [[Address alloc] initWithJSON:d[@"address"] error:e]; if (!self.address) return nil; }
  NSMutableArray *k = [NSMutableArray array]; for (NSDictionary *c in d[@"children"]) { Person *p = [[Person alloc] initWithJSON:c error:e]; if (!p) return nil; [k addObject:p]; } self.children = k;
  return self;
}
- (NSDictionary *)json { NSMutableDictionary *d = [@{@"name": self.name, @"age": @(self.age)} mutableCopy]; if (self.address) d[@"address"] = self.address.json; if (self.children.count) d[@"children"] = [self.children valueForKey:@"json"]; return d; }
@end
