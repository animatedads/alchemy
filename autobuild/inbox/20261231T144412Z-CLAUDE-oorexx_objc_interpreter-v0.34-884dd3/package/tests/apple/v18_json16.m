#import <Foundation/Foundation.h>
/* the five encodings that Apple's page names for JSON data */
int main(void) {
  @autoreleasepool {
    NSStringEncoding e[] = {NSUTF8StringEncoding, NSUTF16LittleEndianStringEncoding, NSUTF16BigEndianStringEncoding, NSUTF32LittleEndianStringEncoding, NSUTF32BigEndianStringEncoding, NSUTF16StringEncoding};
    for (int i = 0; i < 6; i++) { NSError *x = nil; NSArray *a = [NSJSONSerialization JSONObjectWithData:[@"[\"\u00e9\U0001F600\", 5]" dataUsingEncoding:e[i]] options:0 error:&x]; printf("%d %s %d\n", i, [a[0] UTF8String], [a[1] intValue]); }
    NSError *x = nil; printf("%d %ld\n", [NSJSONSerialization JSONObjectWithData:[@"5]" dataUsingEncoding:NSUTF16LittleEndianStringEncoding] options:0 error:&x] == nil, (long)x.code);
  }
  return 0;
}
