int main(){ char* a=new char[3]; a[0]='x';a[1]=0; const char* c=a; std::cout<<c; delete[] a; a=nullptr; c="(gone)"; std::cout<<c; return 0; }
