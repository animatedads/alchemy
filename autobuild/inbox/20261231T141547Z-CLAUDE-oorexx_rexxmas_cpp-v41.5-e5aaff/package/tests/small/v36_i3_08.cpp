 
int main(){ auto f=[]{ return std::make_shared<int>(3); }; std::cout<<*f(); auto p=std::make_shared<std::function<int()>>([]{return 4;}); std::cout<<(*p)(); return 0; }
