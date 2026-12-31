#import <Foundation/Foundation.h>
#include <libkern/OSByteOrder.h>
int main(void) {
 printf("%x %x %x\n", CFSwapInt32HostToBig(0x01020304), CFSwapInt32LittleToHost(0x01020304), CFSwapInt16(258));
 printf("%x %x %llx\n", OSSwapHostToBigInt32(1), OSSwapInt16(1), OSSwapBigToHostInt64(1)); printf("%llx %d\n", htonll(1), CFByteOrderGetCurrent() == CFByteOrderLittleEndian); return 0; }
