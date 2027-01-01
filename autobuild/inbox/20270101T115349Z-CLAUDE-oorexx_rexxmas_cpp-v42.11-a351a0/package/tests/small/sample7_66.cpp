int main(){ char* a=new char[3]; a[0]='x';a[1]=0; const char* c; c=a?a:"(gone)"; delete[] a; a=nullptr; std::cout<<(a == nullptr); return 0; }
