 std::optional<int> n(std::string_view s){ int v{}; auto [p,ec]=std::from_chars(s.data(),s.data()+s.size(),v); if(ec!=std::errc{}||p!=s.data()+s.size()) return std::nullopt; return v; }
int main(){ std::cout<<*n("12")<<*n("-7")<<n("x").has_value()<<n("99999999999").has_value()<<n("1.5").has_value()<<n("").has_value(); return 0; }
