#import <Foundation/Foundation.h>
// a drawing with undo, saved to a file and read back, with progress told: written before trying it
@class Canvas;
@interface Shape : NSObject <NSCoding> @property (nonatomic) NSPoint at; @property (nonatomic, copy) NSString *kind; + (instancetype)kind:(NSString *)k at:(NSPoint)p; @end
@implementation Shape
+ (instancetype)kind:(NSString *)k at:(NSPoint)p { Shape *s = [self new]; s.kind = k; s.at = p; return s; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.kind forKey:@"k"]; [c encodeDouble:self.at.x forKey:@"x"]; [c encodeDouble:self.at.y forKey:@"y"]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super init])) { _kind = [[c decodeObjectForKey:@"k"] copy]; _at = NSMakePoint([c decodeDoubleForKey:@"x"], [c decodeDoubleForKey:@"y"]); } return self; }
@end
@interface Canvas : NSObject @property (readonly) NSUndoManager *undoManager; @property (readonly) NSArray<Shape *> *shapes; - (void)add:(Shape *)s; - (void)remove:(Shape *)s; - (void)move:(Shape *)s to:(NSPoint)p; @end
@implementation Canvas { NSMutableArray *_shapes; }
- (instancetype)init { if ((self = [super init])) { _shapes = [NSMutableArray new]; _undoManager = [NSUndoManager new]; _undoManager.groupsByEvent = NO; } return self; }
- (NSArray *)shapes { return [_shapes copy]; }
- (void)step:(NSString *)name do:(void (^)(void))b { [_undoManager beginUndoGrouping]; b(); if (!_undoManager.isUndoing && !_undoManager.isRedoing) [_undoManager setActionName:name]; [_undoManager endUndoGrouping]; }
- (void)add:(Shape *)s { [_undoManager registerUndoWithTarget:self selector:@selector(remove:) object:s]; [_shapes addObject:s]; }
- (void)remove:(Shape *)s { [_undoManager registerUndoWithTarget:self selector:@selector(add:) object:s]; [_shapes removeObjectIdenticalTo:s]; }
- (void)move:(Shape *)s to:(NSPoint)p { [[_undoManager prepareWithInvocationTarget:self] move:s to:s.at]; s.at = p; }
- (void)show { for (Shape *s in _shapes) printf("%s(%g,%g) ", s.kind.UTF8String, s.at.x, s.at.y); printf("| %s | %s\n", _undoManager.undoActionName.UTF8String, _undoManager.redoActionName.UTF8String); }
@end
int main(void) { @autoreleasepool {
  Canvas *c = [Canvas new]; Shape *a = [Shape kind:@"box" at:NSMakePoint(1, 2)], *b = [Shape kind:@"dot" at:NSMakePoint(3, 4)];
  [c step:@"Add" do:^{ [c add:a]; [c add:b]; }]; [c show];
  [c step:@"Move" do:^{ [c move:a to:NSMakePoint(10, 20)]; [c move:a to:NSMakePoint(11, 21)]; }]; [c show];
  [c.undoManager undo]; [c show]; [c.undoManager undo]; [c show]; [c.undoManager redo]; [c show]; [c.undoManager redo]; [c show];
  [c step:@"Remove" do:^{ [c remove:a]; }]; [c show]; [c.undoManager undo]; [c show];
  __block int told = 0; id seen = [[NSNotificationCenter defaultCenter] addObserverForName:NSUndoManagerDidUndoChangeNotification object:c.undoManager queue:nil usingBlock:^(NSNotification *n) { told++; }];
  [c.undoManager undo]; [c.undoManager redo]; printf("told %d\n", told); [[NSNotificationCenter defaultCenter] removeObserver:seen];
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"rexxmas.drawing"];
  [[NSKeyedArchiver archivedDataWithRootObject:c.shapes] writeToFile:path atomically:YES];
  NSArray<Shape *> *back = [NSKeyedUnarchiver unarchiveObjectWithData:[NSData dataWithContentsOfFile:path]]; for (Shape *s in back) printf("%s %g\n", s.kind.UTF8String, s.at.x);
  NSProgress *p = [NSProgress progressWithTotalUnitCount:back.count]; for (Shape *s in back) { (void)s; p.completedUnitCount += 1; } printf("%g %d\n", p.fractionCompleted, p.isFinished);
  [[NSFileManager defaultManager] removeItemAtPath:path error:NULL]; printf("%d\n", [[NSFileManager defaultManager] fileExistsAtPath:path]);
} return 0; }
