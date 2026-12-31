 #include <vector>
int main(){ std::vector<std::string> v{"x"}; for (auto it = v.begin(); it != v.end(); ++it) { it->append("y"); it->push_back('z'); } std::cout << v[0] << v.begin()->length() << '\n'; const std::vector<std::string> c{"abc"}; std::cout << c.begin()->find('c') << c.cbegin()->at(0) << '\n'; return 0; }
