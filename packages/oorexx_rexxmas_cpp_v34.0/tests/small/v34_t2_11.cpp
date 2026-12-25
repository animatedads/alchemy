int main(){ int a[3]={1,2,3}; memmove(a,a+1,2*sizeof(int)); std::cout<<a[0]<<a[1]<<a[2]; return 0; }
