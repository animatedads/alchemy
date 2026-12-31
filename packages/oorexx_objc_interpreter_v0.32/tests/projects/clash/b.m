#import <Foundation/Foundation.h>
#include "lib/util.h"
typedef NSString *(^Fn)(NSString *);
static char table[5] = "abcd";
static int twice(int x) { static int made; made += 10; return x * 200 + made; }
extern int shared;
static NSString *fp = @"text";
int from_b(int x) { Fn f = ^(NSString *s) { return [s stringByAppendingString:fp]; }; shared += (int)f(@"x").length; return twice(x) + twice(x) + table[1]; }
