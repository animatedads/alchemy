int* f(){ static int a[2]={1,2}; return a; }
int main(){ int* p=f(); std::cout<<(p!=nullptr); return 0; }
