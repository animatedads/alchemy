int main() { int s=0; for(int i=0;i<8;i++) { if(i==2) continue; if(i==5) break; s+=i; } do { s--; } while(s>6); return s; }
