#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <stdexcept>
#include <iomanip>
class Account{ std::string who; long cents; static int made; public: Account(std::string n,long c):who(std::move(n)),cents(c){ ++made; } void take(long c){ if(c>cents) throw std::runtime_error(who+": short by "+std::to_string(c-cents)); cents-=c; } void give(long c){ if(c<=0) throw std::invalid_argument("amount"); cents+=c; } long left() const { return cents; } static int count(){ return made; } };
int Account::made=0;
bool move(Account& a,Account& b,long c){ try{ a.take(c); b.give(c); return true; }catch(const std::runtime_error& e){ std::cout<<"["<<e.what()<<"]"; return false; }catch(...){ a.give(1); throw; } }
int main(){ Account a("Ann",1000),b("Bob",50); std::cout<<move(a,b,300)<<move(b,a,999); try{ move(a,b,0); }catch(const std::logic_error& e){ std::cout<<e.what(); } std::cout<<" "<<std::fixed<<std::setprecision(2)<<a.left()/100.0<<" "<<b.left()/100.0<<" "<<Account::count()<<"\n"; }
