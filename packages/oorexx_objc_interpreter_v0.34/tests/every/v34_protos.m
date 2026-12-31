#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@protocol Mine - (void)hi; @end
@protocol Other @end
@interface A : NSObject <Mine, Other> @end
@implementation A - (void)hi {} @end
int main(void) {
  @autoreleasepool {
    unsigned n = 0, i; int mine = 0, other = 0, copying = 0;
    Protocol * __unsafe_unretained *l = objc_copyProtocolList(&n);
    for (i = 0; i < n; i++) {
      const char *s = protocol_getName(l[i]);
      if (!strcmp(s, "Mine")) mine++; if (!strcmp(s, "Other")) other++; if (!strcmp(s, "NSCopying")) copying++;
    }
    printf("%d %d %d %d %d\n", l != NULL, n >= 2, mine, other, l[n] == nil);
    free(l);
    (void)@protocol(NSCopying);
    printf("%d\n", objc_getProtocol("NSCopying") != nil);
    (void)objc_copyProtocolList(NULL);
  }
  return 0;
}
