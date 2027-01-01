// NSURLConnection loads a file URL, as Apple's does: the data and a response with its length; a file that is not there is an error. Compiled GNUstep fails to in the judge's sandbox.
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  [@"hello\n" writeToFile: @"/tmp/v35load.txt" atomically: YES encoding: NSUTF8StringEncoding error: NULL];
  NSURL *u = [NSURL fileURLWithPath: @"/tmp/v35load.txt"];
  NSURLResponse *r = nil; NSError *e = nil;
  NSData *d = [NSURLConnection sendSynchronousRequest: [NSURLRequest requestWithURL: u] returningResponse: &r error: &e];
  printf("%lu %d %lld %d %s\n", (unsigned long)[d length], r != nil, [r expectedContentLength], e == nil, [[r MIMEType] UTF8String]);
  r = nil; e = nil;
  d = [NSURLConnection sendSynchronousRequest: [NSURLRequest requestWithURL: [NSURL fileURLWithPath: @"/tmp/v35none.txt"]] returningResponse: &r error: &e];
  printf("%d %d %ld\n", d == nil, r == nil, (long)[e code]);
} return 0; }
