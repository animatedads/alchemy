int solve(int r,int cols,int d1,int d2){ if(r==4) return 1; int c=0; for(int i=0;i<4;++i){ int a=1<<i,b=1<<(r+i),d=1<<(r-i+6); if((cols&a)||(d1&b)||(d2&d)) continue; c+=solve(r+1,cols|a,d1|b,d2|d); } return c; }
int main(){ std::cout<<solve(0,0,0,0); return 0; }
