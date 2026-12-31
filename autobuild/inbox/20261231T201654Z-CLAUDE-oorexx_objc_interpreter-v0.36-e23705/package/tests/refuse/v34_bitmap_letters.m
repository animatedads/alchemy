// expect NOT_HERE 4 arc
#import <Foundation/Foundation.h>
int main(void) {
  NSData *d = [[NSCharacterSet letterCharacterSet] bitmapRepresentation];
  return (int)[d length];
}
