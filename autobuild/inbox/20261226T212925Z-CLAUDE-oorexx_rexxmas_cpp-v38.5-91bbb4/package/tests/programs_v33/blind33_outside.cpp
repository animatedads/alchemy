#include <iostream>
#include <string>
class Person{ std::string name; int age; static int n; public: Person(const std::string& s,int a=18); ~Person(); void birthday(int years=1); std::string text() const; static int count(); virtual int kind() const; };
int Person::n=0;
Person::Person(const std::string& s,int a):name(s),age(a){ ++n; }
Person::~Person(){ --n; }
void Person::birthday(int years){ age+=years; }
std::string Person::text() const { return name+":"+std::to_string(age); }
int Person::count(){ return n; }
int Person::kind() const { return 1; }
class Boss:public Person{ public: Boss(const std::string& s):Person(s,40){} int kind() const override; };
int Boss::kind() const { return Person::kind()+1; }
int main(){ Person a("ann"); { Boss b("bob"); b.birthday(5); Person& r=b; std::cout<<r.text()<<r.kind()<<Person::count()<<" "; } a.birthday(); std::cout<<a.text()<<Person::count()<<"\n"; return 0; }
