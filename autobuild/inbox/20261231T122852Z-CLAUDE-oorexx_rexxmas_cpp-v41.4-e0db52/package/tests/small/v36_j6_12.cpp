 
int main(){ int n=0; do{ if(n==2) continue; if(n>4) break; std::cout<<n; }while(++n<10); for(int i=0,j=5;i<j;++i,--j) std::cout<<i<<j; int k=3; while(k--) std::cout<<k; switch(n){ case 1: case 5: std::cout<<'A'; [[fallthrough]]; case 6: std::cout<<'B'; break; default: std::cout<<'C'; } goto end; std::cout<<'x'; end: std::cout<<'E'; return 0; }
