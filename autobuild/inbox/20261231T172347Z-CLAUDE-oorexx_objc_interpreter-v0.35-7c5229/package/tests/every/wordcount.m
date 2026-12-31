#import <Foundation/Foundation.h>
int main() { @autoreleasepool {
  NSString *text = @"the quick brown fox jumps over the lazy dog. The dog sleeps; the fox runs!";
  NSCountedSet *cs = [NSCountedSet set];
  [text.lowercaseString enumerateSubstringsInRange:NSMakeRange(0, text.length) options:NSStringEnumerationByWords usingBlock:^(NSString *w, NSRange r, NSRange e, BOOL *stop) { [cs addObject:w]; }];
  NSArray *k = [cs.allObjects sortedArrayUsingComparator:^NSComparisonResult(id a, id b) { NSUInteger x = [cs countForObject:a], y = [cs countForObject:b]; if (x != y) return x > y ? NSOrderedAscending : NSOrderedDescending; return [a compare:b]; }];
  for (NSString *w in [k subarrayWithRange:NSMakeRange(0, 4)]) printf("%-6s %lu\n", w.UTF8String, (unsigned long)[cs countForObject:w]);
  printf("%s\n", [text stringByReplacingOccurrencesOfString:@"the" withString:@"a" options:NSCaseInsensitiveSearch range:NSMakeRange(0, text.length)].UTF8String);
} return 0; }