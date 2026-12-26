#include <iostream>
#include <string>
#include <vector>
#include <cctype>
#include <variant>
#include <stack>
enum class Op{Add='+',Sub='-',Mul='*',Div='/',Open='('};
using Tok=std::variant<double,Op>;
static int prec(Op o){ switch(o){case Op::Add:case Op::Sub:return 1;case Op::Mul:case Op::Div:return 2;default:return 0;} }
std::vector<Tok> rpn(const std::string& s){
  std::vector<Tok> out; std::stack<Op> st; size_t i=0;
  while(i<s.size()){
    char c=s[i];
    if(std::isspace(static_cast<unsigned char>(c))){++i;continue;}
    if(std::isdigit(static_cast<unsigned char>(c))){ size_t n=0; out.emplace_back(std::stod(s.substr(i),&n)); i+=n; continue; }
    if(c=='(') st.push(Op::Open);
    else if(c==')'){ while(st.top()!=Op::Open){out.push_back(st.top());st.pop();} st.pop(); }
    else { Op o=static_cast<Op>(c); while(!st.empty()&&prec(st.top())>=prec(o)){out.push_back(st.top());st.pop();} st.push(o); }
    ++i;
  }
  while(!st.empty()){out.push_back(st.top());st.pop();}
  return out;
}
double eval(const std::vector<Tok>& v){
  std::vector<double> s;
  for(const auto& t:v){ if(const double* d=std::get_if<double>(&t)){s.push_back(*d);continue;}
    double b=s.back();s.pop_back(); double& a=s.back();
    switch(std::get<Op>(t)){case Op::Add:a+=b;break;case Op::Sub:a-=b;break;case Op::Mul:a*=b;break;case Op::Div:a/=b;break;case Op::Open:break;} }
  return s.back();
}
int main(){ for(const char* e:{"1+2*3","(1+2)*3 - 4/8","2.5*(4-(1+1))/10","7-3-2"}) std::cout<<e<<" = "<<eval(rpn(e))<<"\n"; }
