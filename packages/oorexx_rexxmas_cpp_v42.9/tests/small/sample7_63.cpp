int main(){ char* a=new char[3]; a[0]='x';a[1]=0; const char* c=a?a:"(gone)"; std::cout<<c; delete[] a; a=nullptr; c=a?a:"(gone)"; std::cout<<c; return 0; }
