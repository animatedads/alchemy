#include <iostream>
#include <stdexcept>
#include <string>
struct Tx{ std::string n; bool done=false; Tx(std::string s):n(std::move(s)){ std::cout<<"begin "<<n<<"; "; } void commit(){ done=true; std::cout<<"commit "<<n<<"; "; } ~Tx(){ if(!done) std::cout<<"rollback "<<n<<"; "; } };
void step(int k){ Tx t("t"+std::to_string(k)); if(k==2) throw std::invalid_argument("step 2"); t.commit(); }
void all(int n){ Tx outer("all"); try{ for(int i=1;i<=n;i++) step(i); }catch(const std::logic_error& e){ std::cout<<"seen "<<e.what()<<"; "; throw std::runtime_error(std::string("failed: ")+e.what()); } outer.commit(); }
int main(){ all(1); std::cout<<"\n"; try{ all(3); }catch(const std::exception& e){ std::cout<<e.what()<<"\n"; } return 0; }
