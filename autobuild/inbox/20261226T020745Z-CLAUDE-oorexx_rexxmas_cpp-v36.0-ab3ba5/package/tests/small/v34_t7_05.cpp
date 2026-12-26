int main(){ char* a=new char[3]; a[0]='x';a[1]=0; char* b=std::exchange(a,nullptr); std::cout<<b<<(a==nullptr); delete[] b; return 0; }
