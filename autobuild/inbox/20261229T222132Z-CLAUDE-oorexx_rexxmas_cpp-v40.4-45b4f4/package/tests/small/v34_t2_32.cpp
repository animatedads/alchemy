 struct H{char a; char b; double d;};
int main(){ H h{1,2,3.5}; unsigned char b[sizeof(H)]; std::memcpy(b,&h,sizeof h); H k; std::memcpy(&k,b,sizeof k); std::cout<<k.a<<k.b<<k.d; return 0; }
