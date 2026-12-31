#import <Foundation/Foundation.h>
@interface S : NSObject @end
@implementation S - (void)dealloc { printf("S gone\n"); } @end
@interface C : NSObject @property (readonly) NSUndoManager *um; @property (strong) NSMutableArray *l; - (void)add:(S *)s; @end
@implementation C
- (id)init { if ((self = [super init])) { _um = [NSUndoManager new]; _um.groupsByEvent = NO; _l = [NSMutableArray new]; } return self; }
- (void)add:(S *)s { [_um registerUndoWithTarget:self selector:@selector(remove:) object:s]; [_l addObject:s]; }
- (void)remove:(S *)s { [_um registerUndoWithTarget:self selector:@selector(add:) object:s]; [_l removeObjectIdenticalTo:s]; }
- (void)dealloc { printf("C gone\n"); }
@end
int main(void) { @autoreleasepool { @autoreleasepool { C *c = [C new]; [c.um beginUndoGrouping]; [c add:[S new]]; [c.um endUndoGrouping]; [c.um undo]; printf("undone\n"); [c.um redo]; [c.um undo]; } printf("out\n"); } return 0; }
