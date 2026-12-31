#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
printf("%.3f %.3f %.3f %.3f\n",sin(1.0),cos(0.5),atan2(1,2),log(10)); printf("%.2f %.2f %d %.1f\n",exp(1),hypot(3,4),(int)round(2.5),fmax(1,2)); printf("%.4f\n",M_PI); printf("%.3f %.1f\n",tan(0.3),cbrt(27)); printf("%d\n",(int)NSIntegerMax==-1);
} return 0; }
