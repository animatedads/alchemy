 void f(std::string& a, std::string_view b){ a[0]='1'; std::cout<<b; }
int main(){ std::string s="abcdef"; f(s,s); return 0; }
