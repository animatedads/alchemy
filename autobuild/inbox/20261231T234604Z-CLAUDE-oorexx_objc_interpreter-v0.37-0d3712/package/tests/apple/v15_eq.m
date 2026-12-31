#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { id n = nil;
 printf("%d%d%d%d%d%d%d%d%d\n", [@"a" isEqualToString:n], [@[@1] isEqualToArray:n], [@{@1:@1} isEqualToDictionary:n], [[NSSet set] isEqualToSet:n], [[NSDate date] isEqualToDate:n], [[NSData data] isEqualToData:n], [[NSOrderedSet orderedSet] isEqualToOrderedSet:n], [[NSIndexSet indexSet] isEqualToIndexSet:n], [@1 isEqualToNumber:@1.0]);
 printf("%d%d%d%d\n", [@"abc" hasPrefix:@""], [[NSObject class] isEqual:[NSObject class]], [[NSObject class] hash] == [[NSObject class] hash], [@1e100 hash] == [@1e100 hash]);
 printf("%d%d\n", [@[] containsObject:n], [[NSSet set] containsObject:n]); } return 0; }
