#include "task2.h"
#include <stdio.h>
#include <stdlib.h>
int main(int argc,char**argv){
 if(argc!=3)return 2;
 unsigned char b[131072],m[65536];
 FILE*f=fopen(argv[1],"rb");if(!f)return 2;size_t n=fread(b,1,sizeof b,f);fclose(f);
 f=fopen(argv[2],"rb");if(!f)return 2;size_t z=fread(m,1,sizeof m,f);fclose(f);
 crx2_task t;if(!crx2_decode(&t,b,n)){puts("decode failed");return 1;}
 rxvml_context*c=rxvml_create(NULL,0);int l=rxvml_load_module_buffer(c,m,z);
 unsigned char*out=NULL;size_t len=0;int rc=crx2_invoke(c,&t,&out,&len);
 const char*err=NULL;rxvml_last_error(c,&err);
 printf("load=%d rc=%d len=%zu err=%s\n",l,rc,len,err?err:"none");
 free(out);rxvml_destroy(c);return rc!=0;
}
