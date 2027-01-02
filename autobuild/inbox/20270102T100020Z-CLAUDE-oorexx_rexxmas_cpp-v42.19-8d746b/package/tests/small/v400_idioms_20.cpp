 #include <string>
int main(){ std::vector<std::string> v{"b","a"}; std::vector<std::string>::iterator it = std::min_element(v.begin(), v.end()); std::cout << it->c_str() << it->compare("a") << it->empty() << '\n'; std::string s = "xyz"; auto si = s.begin(); std::cout << *si << s.end()[-1] << '\n'; std::string_view sv = s; std::cout << *sv.begin() << sv.rbegin()[0] << '\n'; return 0; }
