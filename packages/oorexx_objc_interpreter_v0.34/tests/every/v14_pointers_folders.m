#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSPointerArray *p = [NSPointerArray strongObjectsPointerArray];
  [p addPointer:(__bridge void *)@"a"]; [p addPointer:NULL]; [p addPointer:(__bridge void *)@"c"]; [p insertPointer:(__bridge void *)@"b" atIndex:1];
  printf("%lu %lu\n", (unsigned long)p.count, (unsigned long)p.allObjects.count); [p removePointerAtIndex:0]; [p replacePointerAtIndex:0 withPointer:(__bridge void *)@"B"];
  for (NSUInteger i = 0; i < p.count; i++) printf("%s ", [(__bridge NSString *)[p pointerAtIndex:i] UTF8String] ?: "-"); printf("\n"); p.count = 5; printf("%lu\n", (unsigned long)p.count);
  NSFileManager *m = [NSFileManager defaultManager]; NSString *top = [NSTemporaryDirectory() stringByAppendingPathComponent:@"v14_walk"]; [m removeItemAtPath:top error:NULL];
  [m createDirectoryAtPath:[top stringByAppendingPathComponent:@"in/deep"] withIntermediateDirectories:YES attributes:nil error:NULL];
  for (NSString *n in @[@"x.txt", @"in/y.txt", @"in/deep/z.txt"]) [@"hello" writeToFile:[top stringByAppendingPathComponent:n] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  NSMutableArray *all = [NSMutableArray array]; NSDirectoryEnumerator *e = [m enumeratorAtPath:top]; NSString *n; unsigned long long size = 0;
  while ((n = [e nextObject])) { [all addObject:n]; if ([e.fileAttributes[NSFileType] isEqual:NSFileTypeRegular]) size += [e.fileAttributes fileSize]; }
  printf("%s %llu\n", [[all sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@" "].UTF8String, size);
  int k = 0; e = [m enumeratorAtPath:top]; while ((n = [e nextObject])) { k++; if ([n isEqual:@"in"]) [e skipDescendants]; } printf("%d\n", k);
  [m removeItemAtPath:top error:NULL];
} return 0; }
