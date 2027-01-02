#include <iostream>
#include <map>
#include <string>
#include <functional>
#include <vector>
#include <optional>
#include <tuple>
#include <iomanip>
#include <numeric>
#include <sstream>
#include <algorithm>
enum class Kind{Food,Tool,Toy};
std::ostream& operator<<(std::ostream& o,Kind k){ static const char* n[]={"food","tool","toy"}; return o<<n[static_cast<int>(k)]; }
class Money{ long c; public: constexpr Money(long x=0):c(x){} friend constexpr Money operator+(Money a,Money b){return {a.c+b.c};} friend constexpr Money operator*(Money a,int n){return {a.c*n};} auto operator<=>(const Money&) const=default; friend std::ostream& operator<<(std::ostream& o,Money m){ auto f=o.fill(); o<<m.c/100<<'.'<<std::setw(2)<<std::setfill('0')<<m.c%100; o.fill(f); return o; } Money& operator+=(Money o){c+=o.c;return *this;} };
constexpr Money operator""_p(unsigned long long x){return Money(static_cast<long>(x));}
struct Item{ std::string name; Kind kind; Money price; int qty=1; };
class Store{ std::vector<Item> v; public: void add(Item i){v.push_back(std::move(i));} std::optional<std::reference_wrapper<Item>> find(std::string_view n){ auto it=std::find_if(v.begin(),v.end(),[&](const Item& i){return i.name==n;}); if(it==v.end()) return std::nullopt; return *it; }
 template<class F> auto group(F f) const { std::map<std::invoke_result_t<F,const Item&>,std::vector<const Item*>> m; for(auto& i:v) m[f(i)].push_back(&i); return m; } Money total() const { return std::accumulate(v.begin(),v.end(),Money{},[](Money m,const Item& i){return m+i.price*i.qty;}); } const auto& all() const {return v;} };
int main(){ Store s; s.add({"apple",Kind::Food,45_p,10}); s.add({.name="saw",.kind=Kind::Tool,.price=1299_p}); s.add({"yoyo",Kind::Toy,350_p,2}); s.add({"bread",Kind::Food,120_p});
 if(auto i=s.find("saw")) i->get().qty+=2; std::cout<<s.find("nope").has_value()<<' '<<s.total()<<'\n'; for(auto& [k,is]:s.group([](const Item& i){return i.kind;})){ std::cout<<std::left<<std::setw(6)<<k<<std::right; Money t; for(auto* p:is) t+=p->price*p->qty; std::cout<<std::setw(4)<<is.size()<<" | "<<t<<'\n'; }
 auto v=s.all(); std::stable_sort(v.begin(),v.end(),[](auto& a,auto& b){return std::tie(a.kind,b.price)<std::tie(b.kind,a.price);}); for(auto& i:v) std::cout<<std::setw(7)<<i.name<<std::setw(3)<<i.qty; std::cout<<'\n'<<std::boolalpha<<(45_p<46_p)<<std::max({3_p,9_p,4_p})<<'\n'; }
