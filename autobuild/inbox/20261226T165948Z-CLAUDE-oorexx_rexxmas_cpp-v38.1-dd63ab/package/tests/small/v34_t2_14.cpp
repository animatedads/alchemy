int main(){ double d=1.5; unsigned long long u; memcpy(&u,&d,sizeof u); std::cout<<std::hex<<u; return 0; }
