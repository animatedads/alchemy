#include <iostream>
#include <regex>
#include <string>
#include <iterator>
int main(){ std::string big; for (int i = 0; i < 3000; ++i) big += "ab"; big += "c";
 std::cout << std::regex_match(big, std::regex("(ab)*c")) << std::regex_match(big, std::regex("(?:a|b)+c")) << std::regex_search(big, std::regex("b+c$")) << std::regex_replace(big, std::regex("ab"), "").size();
 std::string words; for (int i = 0; i < 800; ++i) words += "w" + std::to_string(i) + " "; std::regex w("\\w+"); std::cout << ' ' << std::distance(std::sregex_iterator(words.begin(), words.end(), w), std::sregex_iterator());
 std::smatch m; std::cout << std::regex_search(big, m, std::regex("((a)(b))+c")) << m[1] << m.position(0) << ' ' << std::regex_match(std::string(5000, 'x'), std::regex("(x|y)*")); }
