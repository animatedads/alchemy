int main(){ char b[8]="ab"; std::cout<<std::string(b,1)<<'|'<<std::string(b,b+2)<<std::string(&b[0],&b[1]); return 0; }
