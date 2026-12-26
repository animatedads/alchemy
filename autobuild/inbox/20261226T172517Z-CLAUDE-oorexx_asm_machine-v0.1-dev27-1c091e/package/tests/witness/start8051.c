/* start8051.c - runs entry() of compiled8.c on a bare 8051 and sends its result, low byte first, through the
 * serial port; then it stops as firmware stops.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <8052.h>
extern unsigned short entry(void);
static void put(unsigned char c){ SBUF=c; while(!TI); TI=0; }
void main(void){ unsigned short r; SCON=0x50; r=entry(); put(r); put(r>>8); for(;;); }
