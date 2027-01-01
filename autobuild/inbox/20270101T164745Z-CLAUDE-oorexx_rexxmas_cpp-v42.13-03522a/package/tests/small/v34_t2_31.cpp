int main(){ unsigned x=0x01020304; unsigned char b[4]; std::memcpy(b,&x,4); std::cout<<(int)b[0]<<(int)b[3]; b[0]=9; std::memcpy(&x,b,4); std::cout<<" "<<x; return 0; }
