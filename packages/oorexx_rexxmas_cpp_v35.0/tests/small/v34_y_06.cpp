struct B{ int d[4]; int g[2][2]={{1,2},{3,4}}; void fill(){ for(int i=0;i<4;++i) d[i]=i*i; } int* raw(){ return d; } int at(int i) const { return d[i]; } int* row(int r){ return g[r]; } };
int main(){ B b; b.fill(); std::cout<<b.at(2)<<*b.raw(); b.raw()[1]=9; std::cout<<b.at(1)<<b.g[1][0]; b.row(1)[0]=5; std::cout<<b.g[1][0]; return 0; }
