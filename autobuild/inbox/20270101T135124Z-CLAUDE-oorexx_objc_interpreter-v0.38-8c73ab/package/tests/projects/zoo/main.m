#import "Animal.h"
#import "Owner.h"
#define X(a) COLOR_##a,
enum { 
#include "colors.def"
  COLOR_N };
#undef X
int main(void) {
  @autoreleasepool {
    __block int heard = 0;
    [[NSNotificationCenter defaultCenter] addObserverForName:AnimalDidSpeak object:nil queue:nil usingBlock:^(NSNotification *n) { heard++; }];
    Owner *o = [Owner new];
    for (NSString *s in @[@"rex", @"tom"]) [o adopt:[[Animal alloc] initWithName:s]];
    for (Animal *a in o.pets) NSLog(@"%@ %d", [a speak], a.owner == o);
    NSLog(@"%ld %d", (long)[Animal count], heard);
    const char *names[] = {
#define X(a) #a,
#include "colors.def"
#undef X
    };
    NSLog(@"%d %s", COLOR_N, names[COLOR_green]);
  }
  return 0;
}
