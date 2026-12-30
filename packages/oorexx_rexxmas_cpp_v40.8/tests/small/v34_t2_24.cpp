int main(){ int* p=(int*)std::malloc(2*sizeof(int)); p[0]=1;p[1]=2; std::cout<<p[0]+p[1]; std::free(p); return 0; }
