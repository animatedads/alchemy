#import "Bus.h"
#import "NSObject+Tag.h"
static NSString *const Ping = @"ping";
@interface Ear : NSObject @property int heard; @end
@implementation Ear
- (instancetype)initWithName:(NSString *)n { if (self = [super init]) { self.tag = n; __weak typeof(self) w = self; [[Bus main] on:Ping owner:self do:^(id s, NSDictionary *i) { __strong typeof(w) self = w; self.heard += [i[@"n"] intValue]; }]; } return self; }
- (void)dealloc { NSLog(@"bye %@", self.tag); }
@end
int main() { @autoreleasepool {
  Ear *a = [[Ear alloc] initWithName:@"a"]; 
  @autoreleasepool { Ear *b = [[Ear alloc] initWithName:@"b"]; NSLog(@"%lu", [[Bus main] post:Ping from:nil info:@{@"n": @2}]); NSLog(@"%d", b.heard); }
  id t = [[Bus main] on:Ping owner:a do:^(id s, NSDictionary *i) { NSLog(@"extra %@", [s tag]); }];
  NSLog(@"%lu", [[Bus main] post:Ping from:a info:@{@"n": @3}]); [[Bus main] off:t]; NSLog(@"%lu %d", [[Bus main] post:Ping from:a info:nil], a.heard);
} return 0; }
