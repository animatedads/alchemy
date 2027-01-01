import qrcode, barcode, random
from barcode.writer import ImageWriter
from PIL import Image, ImageFilter
O='/tmp/codes/'
q=qrcode.QRCode(box_size=10,border=4); q.add_data('https://rasenfalcon.example/outlet/17?ü=é'); q.make(); q.make_image().convert('RGB').save(O+'qr.png')
for kind,text,name in (('code128','OUT-17/B2 kitchen','c128'),('ean13','501234567890','ean13'),('ean8','9638507','ean8'),('code39','APPL42','c39')):
    barcode.get(kind,text,writer=ImageWriter()).save(O+name,{'module_width':0.33,'quiet_zone':6})
def scene(name,out,turn,width):
    c=Image.open(O+name).convert('RGB'); c=c.resize((width,int(c.height*width/c.width)),Image.LANCZOS)
    bg=Image.new('RGB',(1280,960),(120,110,100)); px=bg.load()
    for _ in range(60000): px[random.randrange(1280),random.randrange(960)]=(random.randrange(70,170),)*3
    m=Image.new('L',c.size,255); c=c.rotate(turn,expand=True,resample=Image.BICUBIC); m=m.rotate(turn,expand=True)
    bg.paste(c,((1280-c.width)//2,(960-c.height)//2),m); bg.filter(ImageFilter.GaussianBlur(0.8)).save(out,quality=88)
scene('c128.png',O+'cam128.jpg',4,620); scene('qr.png',O+'camqr.jpg',12,430); scene('ean13.png',O+'camean.jpg',-5,560)
Image.new('RGB',(1280,960),(90,90,90)).save(O+'none.jpg')
exec(open('/tmp/mkcodes.py').read().split("scene('c128")[0])
import os
random.seed(77)
for n,f,lo in (('c128.png','c128',450),('ean13.png','ean13',200),('c39.png','c39',300)):
    os.makedirs('/tmp/codes/v_'+f,exist_ok=True)
    for k in range(250): scene(n,'/tmp/codes/v_%s/%03d.jpg'%(f,k),random.uniform(-20,20),random.randrange(lo,950))
