#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSMutableArray *a=[@[@3,@1,@2] mutableCopy]; [a sortUsingComparator:^NSComparisonResult(id x,id y){ return [y compare:x]; }]; [a removeObjectsAtIndexes:[NSIndexSet indexSetWithIndex:0]]; NSUInteger i=[a indexOfObjectPassingTest:^BOOL(id o,NSUInteger n,BOOL *s){ return [o intValue]==1; }]; printf("%s %lu\n",[[a componentsJoinedByString:@","] UTF8String],(unsigned long)i); [a removeObjectsInRange:NSMakeRange(0,1)]; [a insertObject:@9 atIndex:0]; NSArray *t=[a filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"self > 5"]]; printf("%lu\n",(unsigned long)t.count);
} return 0; }
