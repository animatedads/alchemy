// expect ARCHIVE_BYTES 6
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSData *a = [NSKeyedArchiver archivedDataWithRootObject:@[@1]], *b = [NSKeyedArchiver archivedDataWithRootObject:@[@1]];
 printf("%d\n", [[NSKeyedUnarchiver unarchiveObjectWithData:a] isEqual:[NSKeyedUnarchiver unarchiveObjectWithData:b]]);
 printf("%d\n", [a isEqualToData:b]); } return 0; }
