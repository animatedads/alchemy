#include <iostream>
#include <type_traits>
#include <tuple>
#include <string>
#include <array>
#include <utility>
#include <any>
#include <typeindex>
#include <unordered_map>
#include <functional>
#include <vector>
template<class... T> struct TypeList{ static constexpr std::size_t size=sizeof...(T); }; template<class L> struct Front; template<class H,class... T> struct Front<TypeList<H,T...>>{ using type=H; }; template<class L,class X> struct Push; template<class... T,class X> struct Push<TypeList<T...>,X>{ using type=TypeList<T...,X>; }; template<class L> struct Rev{ using type=L; }; template<class H,class... T> struct Rev<TypeList<H,T...>>{ using type=typename Push<typename Rev<TypeList<T...>>::type,H>::type; };
template<class T> constexpr const char* nm(){ if constexpr(std::is_same_v<T,int>) return "int"; else if constexpr(std::is_same_v<T,char>) return "char"; else return "other"; } template<class... T> void show(TypeList<T...>){ ((std::cout<<nm<T>()<<','),...); }
template<int N> struct Fizz{ static std::string s(){ return Fizz<N-1>::s()+(N%15==0?"FB":N%3==0?"F":N%5==0?"B":std::to_string(N))+" "; } }; template<> struct Fizz<0>{ static std::string s(){return "";} };
class Bus{ std::unordered_map<std::type_index,std::vector<std::function<void(const std::any&)>>> h; public: template<class E,class F> void on(F f){ h[typeid(E)].push_back([f](const std::any& a){ f(std::any_cast<const E&>(a)); }); } template<class E> int emit(const E& e){ int n=0; if(auto it=h.find(typeid(E));it!=h.end()) for(auto& f:it->second){ f(e); ++n; } return n; } };
struct Hit{int dmg;}; struct Say{std::string t;};
template<class T,std::size_t... I> void pt(const T& t,std::index_sequence<I...>){ ((std::cout<<(I?", ":"")<<std::get<I>(t)),...); } template<class... A> std::ostream& operator<<(std::ostream& o,const std::tuple<A...>& t){ o<<'('; pt(t,std::index_sequence_for<A...>{}); return o<<')'; }
template<class F,class... A> auto curry(F f,A... a){ if constexpr(std::is_invocable_v<F,A...>) return f(a...); else return [=](auto x){ return curry(f,a...,x); }; }
int main(){ using L=TypeList<int,char,double>; std::cout<<L::size<<nm<Front<L>::type>(); show(Rev<L>::type{}); std::cout<<'\n'<<Fizz<15>::s()<<'\n'; Bus b; int hp=10; b.on<Hit>([&](const Hit& h){hp-=h.dmg;}); b.on<Hit>([](const Hit& h){std::cout<<"hit"<<h.dmg;}); b.on<Say>([](const Say& s){std::cout<<s.t;}); std::cout<<b.emit(Hit{3})<<b.emit(Say{"hi"})<<b.emit(1)<<hp<<'\n'; std::cout<<std::make_tuple(1,"x",2.5)<<curry([](int a,int b,int c){return a*b+c;})(2)(3)(4)<<'\n'; }
