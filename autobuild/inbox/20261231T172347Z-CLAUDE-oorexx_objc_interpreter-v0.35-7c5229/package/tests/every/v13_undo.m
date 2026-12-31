#import <Foundation/Foundation.h>
@interface D : NSObject @property (strong) NSUndoManager *um; @property (nonatomic, copy) NSString *name; @property (nonatomic) int size; @end
@implementation D
- (void)setName:(NSString *)n { [self.um registerUndoWithTarget:self selector:@selector(setName:) object:_name]; [self.um setActionName:@"Rename"]; _name = [n copy]; }
- (void)setSize:(int)s { [[self.um prepareWithInvocationTarget:self] setSize:_size]; [self.um setActionName:@"Resize"]; _size = s; }
@end
static void say(D *d) { printf("%s %d | %d %d | %s | %s\n", d.name ? d.name.UTF8String : "-", d.size, d.um.canUndo, d.um.canRedo, d.um.undoMenuItemTitle.UTF8String, d.um.redoMenuItemTitle.UTF8String); }
int main(void) { @autoreleasepool {
 D *d = [D new]; NSUndoManager *u = [NSUndoManager new]; u.groupsByEvent = NO; d.um = u;
 [u beginUndoGrouping]; d.name = @"one"; [u endUndoGrouping]; say(d);
 [u beginUndoGrouping]; d.name = @"two"; d.size = 5; [u endUndoGrouping]; say(d);
 [u undo]; say(d); [u undo]; say(d); [u redo]; say(d); [u redo]; say(d); [u undo];
 [u beginUndoGrouping]; d.size = 9; [u endUndoGrouping]; say(d);
 [u disableUndoRegistration]; d.size = 1; [u enableUndoRegistration]; [u undo]; say(d);
 @try { d.size = 3; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
 @try { [u endUndoGrouping]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
 [u removeAllActions]; say(d); u.levelsOfUndo = 2; for (int i = 1; i < 5; i++) { [u beginUndoGrouping]; d.size = i * 10; [u endUndoGrouping]; } [u undo]; [u undo]; say(d);
 [u removeAllActions]; u.groupsByEvent = YES; d.size = 7; printf("%ld\n", (long)u.groupingLevel); [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]]; printf("%ld\n", (long)u.groupingLevel); [u undo]; say(d); d.um = nil;
} return 0; }
