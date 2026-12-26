int main(){ char b[16]; std::memset(b,0,sizeof(b)); std::strncpy(b,"hello",sizeof(b)-1); std::cout<<b<<std::strlen(b); return 0; }
