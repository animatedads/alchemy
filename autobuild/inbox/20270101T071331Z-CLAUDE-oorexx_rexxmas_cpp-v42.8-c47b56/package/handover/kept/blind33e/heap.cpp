#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<typename T,typename C=std::less<T>> class Heap{ std::vector<T> a; C less; void up(size_t i){ while(i&&less(a[(i-1)/2],a[i])){ std::swap(a[(i-1)/2],a[i]); i=(i-1)/2; } } void down(size_t i){ for(;;){ size_t m=i,l=2*i+1,r=l+1; if(l<a.size()&&less(a[m],a[l])) m=l; if(r<a.size()&&less(a[m],a[r])) m=r; if(m==i) return; std::swap(a[i],a[m]); i=m; } } public: void push(T x){ a.push_back(std::move(x)); up(a.size()-1); } T pop(){ T t=std::move(a.front()); a.front()=std::move(a.back()); a.pop_back(); if(!a.empty()) down(0); return t; } bool empty() const { return a.empty(); } };
struct ByLen{ bool operator()(const std::string& x,const std::string& y) const { return x.size()<y.size(); } };
int main(){ Heap<int> h; for(int x:{5,1,8,3,9,2}) h.push(x); while(!h.empty()) std::cout<<h.pop()<<" "; Heap<std::string,ByLen> s; for(const char* w:{"aa","a","aaaa","aaa"}) s.push(w); std::cout<<s.pop()<<s.pop().size()<<"\n"; }
