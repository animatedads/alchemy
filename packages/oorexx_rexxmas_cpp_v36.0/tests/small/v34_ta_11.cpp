 template<typename T> std::string f(const T& x){ if constexpr(std::is_same_v<T,bool>) return x?"y":"n"; else { std::string r="["; for(const auto& e:x) r+=f(e); return r+"]"; } }
int main(){ std::cout<<f(std::vector<std::vector<bool>>{{true},{}}); return 0; }
