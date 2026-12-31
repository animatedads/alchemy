// expect NOT_HERE 4 arc
#import <Foundation/Foundation.h>
int main(void) {
  NSPointerFunctions *f = [NSPointerFunctions pointerFunctionsWithOptions: NSPointerFunctionsCStringPersonality];
  return f != nil;
}
