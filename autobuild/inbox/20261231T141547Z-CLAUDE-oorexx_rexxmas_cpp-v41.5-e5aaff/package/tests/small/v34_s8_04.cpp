int main(){ char buf[16]; std::strcpy(buf,"hello"); std::strcat(buf," c"); std::cout<<buf<<std::strlen(buf)<<(std::strcmp(buf,"hello")>0); return 0; }
