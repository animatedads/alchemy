// u.txt, ./u.txt, a file URL of it and the current directory's name with it are one file, as on a Mac. Compiled GNUstep cannot make the folder in the judge's sandbox.
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSFileManager *m = [NSFileManager defaultManager];
  NSString *cwd = [m currentDirectoryPath];
  [@"hello\n" writeToFile: @"u.txt" atomically: YES encoding: NSUTF8StringEncoding error: NULL];
  NSURL *u = [NSURL fileURLWithPath: @"u.txt"];
  NSString *full = [cwd stringByAppendingPathComponent: @"u.txt"];
  printf("%d %d\n", (int)[[u path] isEqualToString: full], (int)[[NSData dataWithContentsOfURL: u] length]);
  printf("%d %d %d\n", [m fileExistsAtPath: @"./u.txt"], [m fileExistsAtPath: full], (int)[[NSString stringWithContentsOfFile: full encoding: NSUTF8StringEncoding error: NULL] length]);
  [m createDirectoryAtPath: @"d" withIntermediateDirectories: NO attributes: nil error: NULL];
  [@"a" writeToFile: [cwd stringByAppendingPathComponent: @"d/a"] atomically: NO encoding: NSUTF8StringEncoding error: NULL];
  [@"b" writeToFile: @"d/b" atomically: NO encoding: NSUTF8StringEncoding error: NULL];
  for (NSString *n in [[m contentsOfDirectoryAtPath: @"d" error: NULL] sortedArrayUsingSelector: @selector(compare:)]) printf("%s ", [n UTF8String]);
  printf("| %lu %lu\n", (unsigned long)[[m contentsOfDirectoryAtPath: @"." error: NULL] count], (unsigned long)[[m contentsOfDirectoryAtPath: cwd error: NULL] count]);
  [m moveItemAtPath: @"d" toPath: [cwd stringByAppendingPathComponent: @"e"] error: NULL];
  printf("%d %d\n", [m fileExistsAtPath: @"d/a"], [m fileExistsAtPath: @"e/b"]);
} return 0; }
