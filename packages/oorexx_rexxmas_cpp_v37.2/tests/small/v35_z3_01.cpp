int main(){ int b[2]={7,8}; int* p=new int[3]; std::copy(b,b+2,p); std::cout<<p[1]; std::copy(b,b+2,p+1); std::cout<<p[2]; delete[] p; return 0; }
