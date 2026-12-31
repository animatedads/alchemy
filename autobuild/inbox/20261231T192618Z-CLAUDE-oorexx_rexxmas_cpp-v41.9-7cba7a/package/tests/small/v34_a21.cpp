#include <optional>
#include <variant>
int main(){ std::variant<int,std::string> v=5; std::cout<<std::get<int>(v)<<v.index(); v=std::string("ab"); std::cout<<std::get<std::string>(v)<<v.index()<<std::holds_alternative<int>(v); std::visit([](auto& x){ std::cout<<x; },v); try{ std::get<int>(v); }catch(const std::bad_variant_access&){ std::cout<<"bad"; } std::optional<std::string> o; std::cout<<o.has_value(); o="x"; o->push_back(66); std::cout<<*o<<o->size(); o.reset(); std::cout<<o.value_or("z"); return 0; }
