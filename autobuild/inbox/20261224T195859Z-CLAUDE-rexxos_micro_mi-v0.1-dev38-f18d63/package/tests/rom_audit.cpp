// Admission only: never maps executable pages or calls library code.
#include "RomLibraries.hpp"
#include <cstdio>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/stat.h>
int main(int argc,char **argv){
 if(argc<3||argc>34){std::fprintf(stderr,"usage: %s ELF export [export...]\n",argv[0]);return 2;}
 int fd=open(argv[1],O_RDONLY);struct stat st{};
 if(fd<0||fstat(fd,&st)||st.st_size<=0||st.st_size>64*1024*1024){if(fd>=0)close(fd);return 2;}
 size_t n=st.st_size;void *m=mmap(nullptr,n,PROT_READ,MAP_PRIVATE,fd,0);close(fd);if(m==MAP_FAILED)return 2;
 umi::RomLibrary r{"audit",static_cast<const unsigned char*>(m),n,const_cast<const char *const *>(argv+2),static_cast<size_t>(argc-2)};umi::RomLayout l{};
 bool ok=umi::inspect_rom(r,l);munmap(m,n);
 if(ok)std::printf("ROM1 admitted structurally: RX offset=%zu length=%zu; provenance and mapping policy still required\n",l.exec_offset,l.exec_size);
 else std::puts("ROM1 not admitted: unsupported ELF shape or missing declared export");
 return ok?0:1;
}
