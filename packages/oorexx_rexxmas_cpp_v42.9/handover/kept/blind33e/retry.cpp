#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <stdexcept>
class Net:public std::runtime_error{ int c; public: Net(const std::string& m,int k):std::runtime_error(m),c(k){} int code() const { return c; } };
template<class F> auto retry(int n,F f)->decltype(f(0)){ for(int i=1;;++i){ try{ return f(i); }catch(const Net& e){ std::cout<<e.what()<<e.code()<<" "; if(i==n) throw; } } }
int main(){ std::cout<<retry(3,[](int i){ if(i<3) throw Net("t",i); return i*10; })<<" "; try{ retry(2,[](int i)->int{ throw Net("u",i+5); }); }catch(const std::exception& e){ std::cout<<"last "<<e.what(); } std::cout<<"\n"; }
