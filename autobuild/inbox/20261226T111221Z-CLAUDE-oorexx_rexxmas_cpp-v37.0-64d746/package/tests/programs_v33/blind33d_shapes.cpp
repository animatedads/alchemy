#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <cmath>
#include <iomanip>
class Shape{ public: virtual ~Shape()=default; virtual double area() const=0; virtual std::string name() const=0; bool operator<(const Shape& o) const { return area()<o.area(); } };
class Circle:public Shape{ double r; public: explicit Circle(double x):r(x){} double area() const override { return M_PI*r*r; } std::string name() const override { return "circle"; } };
class Rect:public Shape{ protected: double w,h; public: Rect(double a,double b):w(a),h(b){} double area() const override { return w*h; } std::string name() const override { return "rect"; } };
class Square final:public Rect{ public: explicit Square(double s):Rect(s,s){} std::string name() const override { return "square of "+std::to_string((int)w); } };
int main(){ std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Circle>(1.5)); v.push_back(std::make_unique<Rect>(2,4.5)); v.emplace_back(new Square(2)); std::sort(v.begin(),v.end(),[](const auto& a,const auto& b){ return *a<*b; }); double t=0; for(const auto& s:v){ std::cout<<s->name()<<"="<<s->area()<<" "; t+=s->area(); } std::cout<<std::setprecision(3)<<t<<"\n"; }
