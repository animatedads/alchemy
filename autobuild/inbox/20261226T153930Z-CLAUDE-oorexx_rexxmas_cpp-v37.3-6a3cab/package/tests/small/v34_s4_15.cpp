struct F{ int v; operator int() const { return v; } };
int main(){ F f{3}; double d=f*2+1; std::cout<<d<<f; if(f) std::cout<<"t"; switch(int(f)){ case 3: std::cout<<"3"; } int arr[5]={0,1,2,3,4}; std::cout<<arr[f]<<-f<<(f<4); return 0; }
