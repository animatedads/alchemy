 #include <string>
int main(){ std::string s = "The Quick"; std::transform(s.begin(), s.end(), s.begin(), ::tolower); s.insert(0, ">> "); s.replace(s.find("quick"), 5, "slow"); s.erase(s.size() - 1); std::cout << s << s.rfind('s') << s.compare("a") << std::stoi("42") + std::stod("0.5") << std::to_string(3.5) << '\n'; return 0; }
