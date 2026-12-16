#ifndef UMI_EXPAT_LIBRARY_H
#define UMI_EXPAT_LIBRARY_H
#include <stdint.h>
#include <stddef.h>
#define UMI_EXPAT_ENTRY UINT64_C(0x102000000)
#define UMI_EXPAT_ABI 1u
typedef struct { uint32_t status,error; uint64_t fingerprint; uint32_t elements,attrs,depth,textbytes; uint64_t peak; } umi_xml_result;
_Static_assert(sizeof(umi_xml_result)==40,"XML result ABI");
typedef int (*umi_expat_entry)(unsigned,const unsigned char*,const char*,size_t,umi_xml_result*);
#endif
