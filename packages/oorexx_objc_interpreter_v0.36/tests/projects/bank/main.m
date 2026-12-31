#import "Account.h"
#import "Log.h"
int main() { @autoreleasepool {
  Account *a = [Account new], *b = [Account new]; Done d = ^(BOOL ok, NSError *e) { Log(@"%d %@ %ld", ok, e.domain ?: @"-", (long)e.code); };
  [a move:250 to:b done:d]; [a move:5000 to:b done:d]; [b move:0 to:a done:d];
  Log(@"%@ %@", a.money, b.money); Log(@"plain"); NSLog(@"%lu", (unsigned long)Logger.shared.lines);
} return 0; }
