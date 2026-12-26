 struct F{ int r=0; F(int v):r(v){} }; using Q=F; typedef F R;
int main(){ Q a=3; std::cout<<Q(4).r; return 0; }
