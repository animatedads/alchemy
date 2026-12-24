#import <Foundation/Foundation.h>
@interface Box : NSObject { id _kept; id _copied; id _plain; }
@property (retain) id kept; @property (copy) id copied; @property (assign) id plain;
@end
@implementation Box
@synthesize kept = _kept, copied = _copied, plain = _plain;
- (void)dealloc { [_kept release]; [_copied release]; [super dealloc]; }
@end
int main() {
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; int n = 0;
  Box *b = [[Box alloc] init]; NSObject *o = [[NSObject alloc] init]; NSMutableString *s = [[NSMutableString alloc] initWithString:@"one"];
  b.kept = o;
  n = 1;
  b.kept = nil;
  n = 2;
  b.copied = s;
  n = 3;
  b.copied = @"two";
  n = 4;
  b.plain = o;
  n = 5;
  [s appendString:@" more"];
  n = 6;
  [s release]; [o release];
  printf("%d %s\n", n, [b.copied UTF8String]);
  [b release]; [pool release];
  return 0; }
