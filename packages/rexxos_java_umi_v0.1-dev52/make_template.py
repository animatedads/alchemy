import struct
data=open('guest.elf64','rb').read()
e_phoff=struct.unpack_from('<Q',data,32)[0]
e_phentsize,e_phnum=struct.unpack_from('<HH',data,54)
tmpl=bytearray(40*1024*1024)
for i in range(e_phnum):
    p_type,p_flags,p_offset,p_vaddr,p_paddr,p_filesz,p_memsz,p_align=struct.unpack_from('<IIQQQQQQ',data,e_phoff+i*e_phentsize)
    if p_type==1 and p_filesz:
        tmpl[p_paddr:p_paddr+p_filesz]=data[p_offset:p_offset+p_filesz]
open('guest-ram-preloaded.bin','wb').write(tmpl)
print('guest-ram-preloaded.bin 40MiB')
