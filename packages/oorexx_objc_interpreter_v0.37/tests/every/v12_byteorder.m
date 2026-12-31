#import <Foundation/Foundation.h>
#include <arpa/inet.h>
int main(void) { @autoreleasepool {
 unsigned x = 0x01020304; unsigned char *p = (unsigned char *)&x; printf("%d%d%d%d\n", p[0], p[1], p[2], p[3]);
 printf("%x %x %x %x\n", NSSwapBigIntToHost(x), NSSwapHostIntToBig(x), NSSwapLittleIntToHost(x), NSSwapInt(x));
 printf("%x %x %lx %llx\n", NSSwapHostShortToBig(258), NSSwapShort(513), NSSwapHostLongToBig(5), NSSwapBigLongLongToHost(1));
 printf("%d %d %d\n", NSHostByteOrder() == NS_LittleEndian, NSHostByteOrder() == NS_BigEndian, __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__);
 unsigned char wire[] = {0, 0, 1, 44, 255, 254}; unsigned n; unsigned short s; [[NSData dataWithBytes:wire length:6] getBytes:&n length:4]; memcpy(&s, wire + 4, 2);
 printf("%u %u %d %d\n", ntohl(n), NSSwapBigIntToHost(n), ntohs(s), (short)NSSwapBigShortToHost(s));
 printf("%d %d\n", _Generic(NSSwapInt(1), unsigned: 1, default: 2), _Generic(NSSwapShort(1), unsigned short: 1, default: 2));
} return 0; }
