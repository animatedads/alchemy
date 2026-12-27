#include <iostream>
#include <string>
#include <stdexcept>
 int main(){ std::string s="CBAJ"; std::cout<<"["<<s.substr(2,3)<<"]["<<s.substr(4)<<"]["<<s.substr(4,2)<<"]["<<s.substr(1,std::string::npos)<<"]["<<s.substr(0,0)<<"]["<<s.substr(1,2)<<"]"; try{ s.substr(5); }catch(const std::out_of_range&){ std::cout<<"oor"; } std::cout<<"\n"; }
