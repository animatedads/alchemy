#!/bin/sh
set -e
python3 make_class.py
python3 -c "
for name,file in (('jobs','Jobs'),('counter','Counter'),('boom','Boom'),('fastcounter','FastCounter')):
    data=open(file+'.class','rb').read()
    print('const unsigned char '+name+'_class[]={'+','.join(str(b) for b in data)+'};')
    print('const unsigned '+name+'_class_len='+str(len(data))+';')" > class_data.c
gcc -m64 -O2 -ffreestanding -fno-builtin -fno-tree-loop-distribute-patterns -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mstackrealign -c jvm.c -o jvm.o
gcc -m64 -O2 -ffreestanding -fno-pic -fno-pie -mno-sse -c class_data.c -o class_data.o
gcc -m64 -c boot.S -o boot.o
ld -m elf_x86_64 -T link.ld -o guest.elf64 boot.o jvm.o class_data.o
objcopy -O elf32-i386 guest.elf64 guest.elf
