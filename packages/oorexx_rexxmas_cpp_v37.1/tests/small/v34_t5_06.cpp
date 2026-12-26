int main(){ std::string s="ab"; const std::string& c=s; std::cout<<c.data()<<std::string("xy").data()<<std::strlen(s.data()); std::string e; std::cout<<"["<<e.data()<<"]"; return 0; }
