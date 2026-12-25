#include <sstream>
#include <iomanip>
int main(){ std::ostringstream o; o<<std::setw(5)<<42<<"|"<<std::left<<std::setw(5)<<7<<"|"<<std::setfill('0')<<std::right<<std::setw(4)<<13<<std::hex<<255<<std::dec<<std::boolalpha<<true; std::cout<<o.str()<<std::fixed<<std::setprecision(3)<<3.14159<<" "<<std::scientific<<12345.678; std::istringstream i("3 4.5 abc"); int a; double b; std::string c; i>>a>>b>>c; std::cout<<a<<c<<(i.eof())<<(bool)(i>>a); return 0; }
