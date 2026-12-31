#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSMutableOrderedSet *s = [NSMutableOrderedSet orderedSetWithObjects:@"a", @"b", @"c", nil]; NSMutableIndexSet *i = [NSMutableIndexSet indexSetWithIndex:0]; [i addIndex:3]; [s insertObjects:@[@"a", @"x"] atIndexes:i]; printf("%s\n", [[s array] componentsJoinedByString:@" "].UTF8String);
 s = [NSMutableOrderedSet orderedSetWithObject:@"a"]; [s insertObjects:@[@"a", @"b", @"c"] atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 3)]]; printf("%s\n", [[s array] componentsJoinedByString:@" "].UTF8String);
 @try { [s insertObjects:@[@"z"] atIndexes:[NSIndexSet indexSetWithIndex:9]]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); } } return 0; }
