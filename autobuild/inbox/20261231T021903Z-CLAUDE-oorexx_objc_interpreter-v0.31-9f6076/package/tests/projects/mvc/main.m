#import <Foundation/Foundation.h>
#import "Model/TaskList.h"
#import "Support/NSString+Pad.h"
int main(int argc, const char *argv[]) {
  @autoreleasepool {
    TaskList *l = [TaskList new];
    __block NSMutableArray *seen = [NSMutableArray array];
    l.onChange = ^(NSUInteger left) { [seen addObject:@(left)]; };
    [l addTitles:@"write", @"test", @"ship", nil];
    NSError *e = nil;
    [l[1] finish:&e]; Task *c = [l[1] copy];
    if (![l[1] finish:&e]) NSLog(@"%@ %@ %ld", e.domain, e.localizedDescription, (long)e.code);
    [l[0] finish:NULL];
    for (Task *t in l) NSLog(@"%@|", [t.description padTo:12]);
    NSLog(@"%@ %@ %lu", c, [seen componentsJoinedByString:@","], (unsigned long)l.open);
  }
  return 0;
}
