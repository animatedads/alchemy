int main(){ int* p=(int*)malloc(3*sizeof(int)); memset(p,0,3*sizeof(int)); p[1]=4; std::cout<<p[0]+p[1]+p[2]; free(p); return 0; }
