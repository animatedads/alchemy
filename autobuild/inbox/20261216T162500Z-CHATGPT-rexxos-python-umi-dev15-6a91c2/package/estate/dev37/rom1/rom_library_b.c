__attribute__((visibility("default"))) unsigned long umi_product(unsigned long a,unsigned long b){return a*b;}
__attribute__((visibility("default"))) int umi_console_b(int (*sink)(void *,int,const char *,__SIZE_TYPE__),void *ctx){return sink(ctx,2,"B error\n",8);}
__attribute__((visibility("default"))) int umi_format_b(int (*emit)(int,const char *,...),unsigned long n){return emit(2,"B %lx %d",n,-7);}
