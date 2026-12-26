#include <iostream>
#include <memory>
#include <vector>
#include <numeric>
#include <cmath>
class Shape{ public: virtual double area()const=0; virtual std::unique_ptr<Shape> clone()const=0; virtual ~Shape()=default; };
template<class D> struct Cloned:Shape{ std::unique_ptr<Shape> clone()const override{ return std::make_unique<D>(static_cast<const D&>(*this)); } };
struct Sq final:Cloned<Sq>{ double a; explicit Sq(double x):a(x){} double area()const override{return a*a;} };
struct Tri final:Cloned<Tri>{ double a,b,c; Tri(double x,double y,double z):a(x),b(y),c(z){} double area()const override{ double s=(a+b+c)/2; return std::sqrt(s*(s-a)*(s-b)*(s-c)); } };
int main(){
  std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Sq>(1.5)); v.emplace_back(new Tri(3,4,5));
  std::vector<std::unique_ptr<Shape>> w; for(const auto& s:v) w.push_back(s->clone());
  dynamic_cast<Sq&>(*w[0]).a=2;
  auto sum=[](const auto& x){ return std::accumulate(x.begin(),x.end(),0.0,[](double t,const auto& p){return t+p->area();}); };
  std::cout<<sum(v)<<" "<<sum(w)<<" "<<(dynamic_cast<Tri*>(w[0].get())==nullptr)<<"\n";
}
