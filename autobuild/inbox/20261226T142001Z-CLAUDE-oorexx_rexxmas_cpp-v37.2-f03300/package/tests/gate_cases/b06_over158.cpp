int f(int){ return 1; }
int f(double){ return 2; }
int f(char){ return 3; }
int f(const char*){ return 4; }
int f(const std::string&){ return 5; }
int f(int,int b=4){ return 10+b; }
int g(long){ return 6; }
int g(unsigned){ return 7; }
int h(int a,int b=2,int c=4){ return a*100+b*10+c; }
int main(){
 std::cout<<f(std::string("a"))<<" ";
 return 0;
}
