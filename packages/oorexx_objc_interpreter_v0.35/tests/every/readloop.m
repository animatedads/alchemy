#import <Foundation/Foundation.h>
int main() { @autoreleasepool { char line[64]; int n = 0; double sum = 0; NSMutableArray *words = [NSMutableArray new];
  while (fgets(line, sizeof line, stdin)) { n++; NSString *s = [[NSString stringWithUTF8String:line] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    for (NSString *p in [s componentsSeparatedByString:@" "]) { NSScanner *sc = [NSScanner scannerWithString:p]; double d; if ([sc scanDouble:&d] && sc.isAtEnd) sum += d; else [words addObject:p]; } }
  printf("%d lines, sum %.2f, words %s\n", n, sum, [words componentsJoinedByString:@"+"].UTF8String); fprintf(stderr, "done\n"); } return EXIT_SUCCESS; }