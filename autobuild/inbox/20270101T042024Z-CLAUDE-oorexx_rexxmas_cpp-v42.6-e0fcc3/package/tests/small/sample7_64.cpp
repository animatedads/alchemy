int main(){ char* a=new char[3]; a[0]='x';a[1]=0; const char* c=a; delete[] a; c="(gone)"; std::cout<<c; return 0; }
