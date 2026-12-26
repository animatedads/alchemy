#include <iostream>
#include <map>
#include <string>
#include <stdexcept>
class Account{
  std::string owner; long cents=0;
public:
  Account()=default;
  explicit Account(std::string o,long c=0):owner(std::move(o)),cents(c){}
  void deposit(long c){ if(c<=0) throw std::invalid_argument("deposit must be positive"); cents+=c; }
  void withdraw(long c){ if(c>cents) throw std::runtime_error(owner+" is short of "+std::to_string(c-cents)); cents-=c; }
  long balance()const{return cents;}
  friend std::ostream& operator<<(std::ostream& o,const Account& a){ return o<<a.owner<<": "<<a.cents/100<<"."<<(a.cents%100<10?"0":"")<<a.cents%100; }
};
int main(){
  std::map<int,Account> b;
  b.emplace(7,Account("Ann",1205)); b.emplace(3,Account("Bob")); b[3].deposit(99);
  auto move=[&](int f,int t,long c){ try{ b.at(f).withdraw(c); b.at(t).deposit(c); return true; }catch(const std::out_of_range&){ std::cout<<"no such account\n"; }catch(const std::exception& e){ std::cout<<e.what()<<"\n"; } return false; };
  std::cout<<std::boolalpha<<move(7,3,205)<<" "<<move(3,7,1000)<<" "<<move(9,3,1)<<"\n";
  long sum=0; for(const auto& [id,a]:b){ std::cout<<id<<" "<<a<<"\n"; sum+=a.balance(); }
  std::cout<<sum<<"\n";
}
