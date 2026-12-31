struct V{ int x,y; V(int a=4,int b=4):x(a),y(b){} V operator+(const V& o) const { return V(x+o.x,y+o.y); } V operator*(int k) const { return V(x*k,y*k); } V& operator+=(const V& o){ x+=o.x; y+=o.y; return *this; } bool operator==(const V& o) const { return x==o.x&&y==o.y; } bool operator<(const V& o) const { return x<o.x||(x==o.x&&y<o.y); } int& operator[](int i){ return i?y:x; } int operator()(int k) const { return x*k+y; } V operator-() const { return V(-x,-y); } };
std::ostream& operator<<(std::ostream& o,const V& v){ return o<<"("<<v.x<<","<<v.y<<")"; }
int main(){
 V a,b(5),c(3,3);
 { b[1]=60; b[0]++; std::cout<<b<<" "; }
 return 0;
}
