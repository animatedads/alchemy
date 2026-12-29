 
int main(){ std::optional<std::string> o; std::cout<<o.value_or("none"); o="x"; o->append("y"); std::cout<<*o<<o.has_value(); o.reset(); std::cout<<bool(o); o.emplace(3,'z'); std::cout<<*o; auto p=std::move(o); std::cout<<o->size()<<*p; return 0; }
