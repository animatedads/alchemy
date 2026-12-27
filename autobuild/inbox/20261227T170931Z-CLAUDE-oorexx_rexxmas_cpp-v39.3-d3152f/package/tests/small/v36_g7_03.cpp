 
int main(){ std::string_view p("te"),q{"ab"},e; std::string s="xyz"; std::string_view r(s),t(s.data(),2),u("hello",3); std::cout<<p<<q<<e.empty()<<r<<t<<u; return 0; }
