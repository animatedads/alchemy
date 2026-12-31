#import <Foundation/Foundation.h>
#define T(e) @try { printf("%s: ", #e); id r = (e); printf("%s\n", r ? [[r description] UTF8String] : "nil"); } @catch (NSException *x) { printf("%s %s\n", x.name.UTF8String, x.reason.UTF8String); }
int main(void) { @autoreleasepool { id n = nil, s = @"b", one = @1, u = [NSNull null]; NSArray *a = @[@1];
 T([a objectsAtIndexes:n]) T([NSURL fileURLWithPath:n]) T([a valueForKey:n]) T([[NSObject new] valueForKey:n]) T([[NSUserDefaults standardUserDefaults] objectForKey:n]) T(@([[NSUserDefaults standardUserDefaults] integerForKey:n]))
 T(@([a respondsToSelector:NULL])) T([NSDecimalNumber numberWithLongLong:5]) T([[NSSet setWithObject:@1] setByAddingObjectsFromSet:n]) T([a sortedArrayUsingDescriptors:n]) T([@"x" stringByAppendingString:n]) T([NSJSONSerialization JSONObjectWithData:n options:0 error:NULL])
 T([@"abc" componentsSeparatedByCharactersInSet:s]) T([@"abc" stringByTrimmingCharactersInSet:s]) T([@"abc" stringByAppendingString:one]) T([@"abc" stringByAppendingString:u]) T([NSData dataWithData:s]) T([NSData dataWithContentsOfURL:s]) T([a componentsJoinedByString:one]) T([[NSArray alloc] initWithArray:[NSSet set]]) T([NSJSONSerialization JSONObjectWithData:s options:0 error:NULL])
 T([[NSDecimalNumber one] decimalNumberByAdding:one]) NSURLComponents *c = [NSURLComponents componentsWithString:@"http://a.b/c?d=e#f"]; c.queryItems = nil; c.fragment = nil; T(c.string) NSNumberFormatter *f = [NSNumberFormatter new]; f.locale = nil; f.groupingSeparator = nil; T(@(f.locale != nil)) NSThread.currentThread.name = nil;
 } return 0; }
