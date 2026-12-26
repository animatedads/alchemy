 #define ARGS(a,b,c,d) #a "|" #b "|" #c "|" #d
#define V(a,...) #a "[" #__VA_ARGS__ "]"
#define E(...) "<" #__VA_ARGS__ ">"
int main(){ std::cout<<ARGS(1,(2,3),f(4,5),{6})<<V(x)<<V(x,1,2)<<E()<<E(1); return 0; }
