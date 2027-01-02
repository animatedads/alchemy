#import "Person.h"
static void try(NSString *s) {
  NSError *e = nil; id j = [NSJSONSerialization JSONObjectWithData:[s dataUsingEncoding:NSUTF8StringEncoding] options:0 error:&e];
  if (!j) { NSLog(@"no json"); return; }
  Person *p = [[Person alloc] initWithJSON:j error:&e]; if (!p) { NSLog(@"%@ %ld %@", e.domain, (long)e.code, e.localizedDescription); return; }
  NSLog(@"%@ %ld %@ %@", p.name, (long)p.age, p.address.city, [[p.children valueForKeyPath:@"@max.age"] description]);
  NSData *o = [NSJSONSerialization dataWithJSONObject:p.json options:NSJSONWritingSortedKeys error:NULL];
  NSLog(@"%d", [[NSJSONSerialization JSONObjectWithData:o options:0 error:NULL] isEqual:p.json]);
}
int main() { @autoreleasepool {
  try(@"{\"name\":\"Ada\",\"age\":36,\"address\":{\"city\":\"London\"},\"children\":[{\"name\":\"B\",\"age\":3},{\"name\":\"C\",\"age\":9}]}");
  try(@"{\"name\":\"X\"}"); try(@"{\"name\":5,\"age\":1}"); try(@"{\"name\":\"Y\",\"age\":1,\"address\":{}}"); try(@"{oops");
} return 0; }
