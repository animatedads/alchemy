#include <coroutine>
#include <exception>
#include <iostream>
#include <optional>
#include <ranges>
#include <string>
#include <vector>
#include <utility>
#include <stdexcept>
template<class T> class Gen{ public: struct promise_type{ std::optional<T> cur; std::exception_ptr ex; Gen get_return_object(){return Gen{std::coroutine_handle<promise_type>::from_promise(*this)};} std::suspend_always initial_suspend() noexcept {return {};} std::suspend_always final_suspend() noexcept {return {};} std::suspend_always yield_value(T v){cur=std::move(v); return {};} void return_void(){} void unhandled_exception(){ex=std::current_exception();} }; private: std::coroutine_handle<promise_type> h; explicit Gen(std::coroutine_handle<promise_type> x):h(x){} public: Gen(Gen&& o) noexcept:h(std::exchange(o.h,{})){} ~Gen(){ if(h) h.destroy(); } std::optional<T> next(){ h.resume(); if(h.promise().ex) std::rethrow_exception(h.promise().ex); if(h.done()) return std::nullopt; return h.promise().cur; } };
Gen<int> fib(int n){ int a=0,b=1; while(n--){ co_yield a; a=std::exchange(b,a+b); } }
Gen<std::string> words(std::string s){ std::string w; for(char c:s){ if(c==' '){ if(!w.empty()) co_yield w; w.clear(); } else w+=c; } if(!w.empty()) co_yield w; if(s.size()>12) throw std::runtime_error("long"); }
int main(){ auto g=fib(10); while(auto x=g.next()) std::cout<<*x<<' '; auto w=words("the quick fox"); try{ while(auto x=w.next()) std::cout<<'['<<*x<<']'; }catch(const std::exception& e){ std::cout<<e.what(); } std::vector<int> v{1,2,3,4,5,6}; for(int x:v|std::views::filter([](int i){return i%2==0;})|std::views::transform([](int i){return i*i;})|std::views::reverse) std::cout<<' '<<x; for(auto [i,c]:std::views::iota(0,3)|std::views::transform([](int i){return std::pair(i,char('a'+i));})) std::cout<<i<<c; std::cout<<'\n'; }
