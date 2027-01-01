// Apple: a bitmap representation of a set within the first 65,536 characters is 8,192 bytes. GNUstep answers fewer.
#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    printf("%lu\n", (unsigned long)[[[NSCharacterSet characterSetWithCharactersInString: @"abc"] bitmapRepresentation] length]);
    printf("%lu\n", (unsigned long)[[[NSCharacterSet characterSetWithRange: NSMakeRange(0x100, 2)] bitmapRepresentation] length]);
  }
  return 0;
}
