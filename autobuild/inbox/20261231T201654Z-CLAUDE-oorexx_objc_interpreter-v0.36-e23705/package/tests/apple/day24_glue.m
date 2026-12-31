#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
// event bus, weak observers, undo, state machine, cache: the glue of an app without its screens
typedef void (^Handler)(id payload);
@interface Token : NSObject @property (copy) dispatch_block_t cancel; @end
@implementation Token - (void)dealloc { if (_cancel) _cancel(); } @end
@interface Bus : NSObject + (instancetype)shared; - (Token *)on:(NSString *)topic do:(Handler)h; - (NSUInteger)emit:(NSString *)topic with:(id)p; @end
@implementation Bus { NSMutableDictionary<NSString *, NSMutableDictionary<NSUUID *, Handler> *> *_h; NSMutableArray *_order; }
+ (instancetype)shared { static Bus *b; static dispatch_once_t o; dispatch_once(&o, ^{ b = [[self alloc] init]; }); return b; }
- (instancetype)init { if ((self = [super init])) { _h = [NSMutableDictionary new]; _order = [NSMutableArray new]; } return self; }
- (Token *)on:(NSString *)topic do:(Handler)h {
    NSUUID *u = [NSUUID UUID]; if (!_h[topic]) _h[topic] = [NSMutableDictionary new]; _h[topic][u] = h; [_order addObject:u];
    Token *t = [Token new]; __weak typeof(self) ws = self; t.cancel = ^{ __strong typeof(ws) s = ws; if (!s) return; [s->_h[topic] removeObjectForKey:u]; [s->_order removeObject:u]; }; return t;
}
- (NSUInteger)emit:(NSString *)topic with:(id)p { NSUInteger n = 0; NSDictionary *hs = [_h[topic] copy]; for (NSUUID *u in [_order copy]) { Handler h = hs[u]; if (h) { h(p); n++; } } return n; }
@end
@interface Document : NSObject @property (nonatomic, copy) NSString *text; @property (nonatomic, readonly) NSUndoManager *undo; @property (nonatomic) NSInteger size; @end
@implementation Document
- (instancetype)init { if ((self = [super init])) { _undo = [NSUndoManager new]; _undo.groupsByEvent = NO; _text = @""; _size = 12; } return self; }
- (void)setText:(NSString *)t { if ([t isEqualToString:_text]) return; [[self.undo prepareWithInvocationTarget:self] setText:_text]; [self.undo setActionName:@"Typing"]; _text = [t copy]; [Bus.shared emit:@"text" with:_text]; }
- (void)setSize:(NSInteger)s { [[self.undo prepareWithInvocationTarget:self] setSize:_size]; [self.undo setActionName:@"Size"]; _size = s; }
- (void)edit:(void (^)(Document *))b { [self.undo beginUndoGrouping]; b(self); [self.undo endUndoGrouping]; }
@end
typedef NS_OPTIONS(NSUInteger, Flags) { FlagNone = 0, FlagA = 1 << 0, FlagB = 1 << 1, FlagAll = FlagA | FlagB };
typedef NS_ENUM(NSInteger, State) { Idle, Loading, Ready, Failed, StateCount };
static NSString *const names[StateCount] = { [Idle] = @"idle", [Loading] = @"loading", [Ready] = @"ready", [Failed] = @"failed" };
@interface Machine : NSObject @property (nonatomic, readonly) State state; @property (nonatomic, weak) id<NSObject> owner; - (BOOL)go:(State)s; @end
@implementation Machine
static const uint8_t allowed[StateCount] = { [Idle] = 1 << Loading, [Loading] = 1 << Ready | 1 << Failed, [Ready] = 1 << Loading | 1 << Idle, [Failed] = 1 << Idle };
- (BOOL)go:(State)s { if (!(allowed[_state] >> s & 1)) { printf("no %s -> %s\n", names[_state].UTF8String, names[s].UTF8String); return NO; } [self willChangeValueForKey:@"state"]; _state = s; [self didChangeValueForKey:@"state"]; return YES; }
+ (BOOL)automaticallyNotifiesObserversForKey:(NSString *)k { return ![k isEqualToString:@"state"] && [super automaticallyNotifiesObserversForKey:k]; }
@end
@interface Spy : NSObject @end
@implementation Spy - (void)observeValueForKeyPath:(NSString *)p ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("%s %s->%s\n", (const char *)x, names[[c[NSKeyValueChangeOldKey] integerValue]].UTF8String, names[[c[NSKeyValueChangeNewKey] integerValue]].UTF8String); } @end
int main(void) { @autoreleasepool {
    __block NSMutableArray *heard = [NSMutableArray new]; Token *a = [Bus.shared on:@"text" do:^(id p) { [heard addObject:p]; }]; @autoreleasepool { Token *b = [Bus.shared on:@"text" do:^(id p) { [heard addObject:@"b"]; }]; (void)b; printf("%lu\n", (unsigned long)[Bus.shared emit:@"text" with:@"0"]); }
    Document *d = [Document new]; [d edit:^(Document *x) { x.text = @"one"; }]; [d edit:^(Document *x) { x.text = @"two"; x.size = 20; }]; printf("%s %ld %s\n", d.text.UTF8String, (long)d.size, d.undo.undoActionName.UTF8String);
    [d.undo undo]; printf("%s %ld %d %d %s\n", d.text.UTF8String, (long)d.size, d.undo.canUndo, d.undo.canRedo, d.undo.redoActionName.UTF8String); [d.undo undo]; printf("[%s] %d\n", d.text.UTF8String, d.undo.canUndo); [d.undo redo]; [d.undo redo]; printf("%s %ld\n", d.text.UTF8String, (long)d.size);
    printf("%s\n", [heard componentsJoinedByString:@" "].UTF8String); a.cancel(); a.cancel = nil; printf("%lu\n", (unsigned long)[Bus.shared emit:@"text" with:@"z"]);
    Machine *m = [Machine new]; Spy *s = [Spy new]; [m addObserver:s forKeyPath:@"state" options:NSKeyValueObservingOptionOld | NSKeyValueObservingOptionNew context:"spy"]; [m go:Loading]; [m go:Idle]; [m go:Failed]; [m go:Idle]; [m removeObserver:s forKeyPath:@"state"]; [m go:Loading]; @autoreleasepool { NSObject *o = [NSObject new]; m.owner = o; printf("%d", m.owner != nil); } printf("%d\n", m.owner != nil);
    Flags f = FlagAll; f &= ~FlagA; printf("%lu %d\n", (unsigned long)f, (f & FlagB) == FlagB); [d.undo removeAllActions];
} return 0; }
