 #include <cstring>
int main(){ char a[4]; std::memcpy(a,"abc",4); std::cout<<a; int x[3]={1,2,3},y[3]; std::memcpy(y,x,sizeof x); std::cout<<y[2]; return 0; }
