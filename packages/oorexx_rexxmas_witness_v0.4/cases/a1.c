int main(){ unsigned long v=5; int a=-1; unsigned long r = (1 ? a : v) / 2; return r == 9223372036854775807UL; }
