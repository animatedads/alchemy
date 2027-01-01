#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#define W 6
#define H 6
typedef struct{ uint8_t c[H][W]; } Board;
static int nb(const Board*b,int y,int x){ int n=0; for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++) if(i||j) n+=b->c[(y+i+H)%H][(x+j+W)%W]; return n; }
static Board step(Board b){ Board r; for(int y=0;y<H;y++)for(int x=0;x<W;x++){ int n=nb(&b,y,x); r.c[y][x]=n==3||(n==2&&b.c[y][x]); } return r; }
int main(){ @autoreleasepool{ Board b={{{0,1,0},{0,0,1},{1,1,1}}}; for(int i=0;i<4;i++) b=step(b); for(int y=0;y<H;y++){ NSMutableString*s=[NSMutableString stringWithCapacity:W]; for(int x=0;x<W;x++)[s appendString:b.c[y][x]?@"#":@"."]; puts(s.UTF8String); } } return 0; }
