#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSDate *e = [NSDate dateWithTimeIntervalSince1970:0]; NSDate *d = [e dateByAddingTimeInterval:86400];
  printf("%s\n", [NSString stringWithFormat:@"%@", d].UTF8String); printf("%s\n", d.description.UTF8String); printf("%s\n", [NSString stringWithFormat:@"%@", @[d]].UTF8String); printf("%s\n", [[@{@"k": d} description] UTF8String]); NSLog(@"%@", d); printf("%s\n", [@"at " stringByAppendingFormat:@"%@", e].UTF8String);
  NSUndoManager *u = [NSUndoManager new]; u.groupsByEvent = NO; [u beginUndoGrouping]; [u endUndoGrouping]; printf("%d\n", u.canUndo); [u undo]; printf("%d %d\n", u.canUndo, u.canRedo);
  NSMutableArray *a = [@[@1] mutableCopy]; [u beginUndoGrouping]; [u registerUndoWithTarget:a selector:@selector(removeObject:) object:@1]; [u endUndoGrouping]; [u undo]; printf("%d %d %lu\n", u.canUndo, u.canRedo, (unsigned long)a.count);
} return 0; }
