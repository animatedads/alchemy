struct V3{ double x,y,z; double len() const { return std::sqrt(x*x+y*y+z*z); } V3 cross(const V3& o) const { return {y*o.z-z*o.y,z*o.x-x*o.z,x*o.y-y*o.x}; } };
int main(){ V3 a{1,2,2},b{0,1,0}; auto c=a.cross(b); std::cout<<a.len()<<c.x<<c.y<<c.z<<std::pow(2,10)<<std::hypot(3.0,4.0)<<std::round(2.5)<<std::floor(-1.5)<<std::ceil(1.2); return 0; }
