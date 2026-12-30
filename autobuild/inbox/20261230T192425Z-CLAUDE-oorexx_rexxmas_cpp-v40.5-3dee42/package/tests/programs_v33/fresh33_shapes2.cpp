#include <iostream>
#include <memory>
#include <vector>
#include <string>
struct Shape{ std::string name; Shape(std::string n):name(std::move(n)){} virtual double area() const=0; virtual ~Shape(){ std::cout<<"-"<<name; } };
struct Sq:Shape{ double s; Sq(double k):Shape("sq"),s(k){} double area() const override { return s*s; } };
struct Rc:Shape{ double a,b; Rc(double x,double y):Shape("rc"),a(x),b(y){} double area() const override { return a*b; } ~Rc() override { std::cout<<"r"; } };
int main(){ std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Sq>(2)); v.push_back(std::make_unique<Rc>(2,3.5)); v.emplace_back(new Sq(1.5)); double t=0; for(const auto& p:v){ std::cout<<p->name<<"="<<p->area()<<" "; t+=p->area(); } std::cout<<t<<"\n"; v.erase(v.begin()); std::cout<<" "<<v.size()<<" "; v.clear(); std::cout<<" "<<v.size()<<"\n"; return 0; }
