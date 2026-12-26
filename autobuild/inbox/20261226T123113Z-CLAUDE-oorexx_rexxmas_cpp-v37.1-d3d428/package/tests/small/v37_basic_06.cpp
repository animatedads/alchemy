 int x = 9;
int main(){ int x = 1; { int x = 2; { int x = 3; std::cout<<x<<::x; } std::cout<<x; } std::cout<<x; for(int x = 5; x < 6; ++x) std::cout<<x; if(int x = 7) std::cout<<x; return 0; }
