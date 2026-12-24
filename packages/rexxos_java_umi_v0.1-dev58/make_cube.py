import struct,sys
sys.path.insert(0,'.')
# reuse build() from make_class by exec up to counter definition
src=open('make_class.py').read()
head=src[:src.index("counter_methods=")]
exec(head)
cube_methods=[
 ('cube','(I)I',lambda m,f,c,s: B(0x1a,0x1a,0x68,0x1a,0x68,0xac),2,1),
 ('poly','(I)I',lambda m,f,c,s: B(0x1a,0x1a,0x68,0x10,3,0x68,0x1a,0x05,0x68,0x60,0x04,0x60,0xac),2,1),
]
cube=build('Cube',[],cube_methods)
open('Cube.class','wb').write(cube)
print('Cube',len(cube))
