int main(){ union U{unsigned u; unsigned char b[4];}; U x; x.u=0x01020304; x.b[0]=0xff; std::cout<<std::hex<<x.u<<" "<<(int)x.b[1]; x.u+=1; std::cout<<" "<<x.u; return 0; }
