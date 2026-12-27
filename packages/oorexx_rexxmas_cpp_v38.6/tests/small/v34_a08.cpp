int main(){ int x=5; int& r=x; int y=7; r=y; y=1; std::cout<<x<<r; const int& c=x; x=9; std::cout<<c; int* p=&x; int** pp=&p; **pp=3; std::cout<<x<<*p; int*& rp=p; rp=&y; std::cout<<*p; return 0; }
