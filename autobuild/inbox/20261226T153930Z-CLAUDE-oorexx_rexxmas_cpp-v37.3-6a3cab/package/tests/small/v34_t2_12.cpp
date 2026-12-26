int main(){ int a[4]={1,2,3,4}; int b[4]; memcpy(b,a,sizeof(a)); b[0]=9; std::cout<<a[0]<<b[3]<<b[0]; return 0; }
