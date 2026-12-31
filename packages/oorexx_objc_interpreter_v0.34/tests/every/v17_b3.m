#import <Foundation/Foundation.h>
/* counted by hand: a tree, a visitor, a stack, a string builder; everything given back */
static int alive = 0;
@interface Tree : NSObject { id _value; Tree *_left, *_right; Tree *_parent; }
- (id)initWithValue:(id)v; - (void)insert:(id)v; - (BOOL)remove:(id)v; - (NSUInteger)depth; - (NSArray *)all; - (id)value;
@end
@implementation Tree
- (id)initWithValue:(id)v { self = [super init]; if (self) { _value = [v retain]; alive++; } return self; }
- (void)dealloc { alive--; [_value release]; [_left release]; [_right release]; [super dealloc]; }
- (id)value { return [[_value retain] autorelease]; }
- (void)insert:(id)v {
  Tree **p = [v compare:_value] == NSOrderedAscending ? &_left : &_right;
  if (*p) [*p insert:v]; else { *p = [[Tree alloc] initWithValue:v]; (*p)->_parent = self; }
}
- (Tree *)find:(id)v { NSComparisonResult c = [v compare:_value]; if (c == NSOrderedSame) return self; return c == NSOrderedAscending ? [_left find:v] : [_right find:v]; }
- (BOOL)remove:(id)v {
  Tree *t = [self find:v]; if (!t) return NO;
  if (t->_left && t->_right) { Tree *m = t->_right; while (m->_left) m = m->_left; id w = [m->_value retain]; [t->_right remove:w] || [t dropChild:m]; [t->_value release]; t->_value = w; return YES; }
  if (!t->_parent || t == self) return NO;
  [t->_parent dropChild:t]; return YES;
}
- (BOOL)dropChild:(Tree *)t {
  Tree *k = t->_left ? t->_left : t->_right; [k retain]; Tree **p = _left == t ? &_left : &_right; [*p release]; *p = k; if (k) k->_parent = self; return YES;
}
- (NSUInteger)depth { NSUInteger l = [_left depth], r = [_right depth]; return 1 + MAX(l, r); }
- (void)walk:(void (^)(id))f { [_left walk:f]; f(_value); [_right walk:f]; }
- (NSArray *)all { NSMutableArray *a = [[NSMutableArray alloc] init]; [self walk:^(id v) { [a addObject:v]; }]; return [a autorelease]; }
@end
@interface Stack : NSObject { NSMutableArray *_a; } @property (retain) NSString *title; - (void)push:(id)x; - (id)pop; @end
@implementation Stack
@synthesize title = _title;
- (id)init { if ((self = [super init])) _a = [[NSMutableArray alloc] init]; return self; }
- (void)push:(id)x { [_a addObject:x]; }
- (id)pop { id x = [[[_a lastObject] retain] autorelease]; [_a removeLastObject]; return x; }
- (void)dealloc { self.title = nil; [_a release]; [super dealloc]; }
@end
int main(int argc, char **argv) {
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
  Tree *t = [[Tree alloc] initWithValue:@"m"];
  for (NSString *s in [@"d t b f p w a c e g n q v z" componentsSeparatedByString:@" "]) [t insert:s];
  NSLog(@"%@", [[t all] componentsJoinedByString:@""]); printf("%s %lu %d\n", [[[t all] componentsJoinedByString:@""] UTF8String], (unsigned long)[t depth], alive);
  printf("%d %d %d %d\n", [t remove:@"a"], [t remove:@"d"], [t remove:@"x"], [t remove:@"w"]); printf("%s %d\n", [[[t all] componentsJoinedByString:@""] UTF8String], alive);
  Stack *s = [[Stack alloc] init]; NSMutableString *m = [[NSMutableString alloc] initWithString:@"work"]; s.title = m; [m appendString:@"ing"]; printf("%s %lu\n", [s.title UTF8String], (unsigned long)[m retainCount]); [m release];
  for (int i = 0; i < 3; i++) { NSNumber *n = [[NSNumber alloc] initWithInt:i * i]; [s push:n]; [n release]; } id top = [s pop]; [s push:top]; printf("%d\n", [top intValue] + [[s pop] intValue] + [[s pop] intValue]);
  void (^later)(void) = [^{ printf("later %s\n", [s.title UTF8String]); } copy]; [s release]; later(); [later release];
  [t release]; [pool drain]; printf("%d left\n", alive); return 0;
}
