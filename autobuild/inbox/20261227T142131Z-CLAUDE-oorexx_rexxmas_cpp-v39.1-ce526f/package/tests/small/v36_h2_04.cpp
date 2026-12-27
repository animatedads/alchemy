 
int main(){ int* p=static_cast<int*>(std::malloc(3*sizeof(int))); new(p) int(4); new(p+1) int(5); std::cout<<p[0]+p[1]; std::free(p); return 0; }
