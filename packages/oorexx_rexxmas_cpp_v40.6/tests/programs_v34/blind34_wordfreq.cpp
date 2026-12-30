#include <iostream>
#include <sstream>
#include <map>
#include <string>
#include <vector>
#include <algorithm>
#include <cctype>
int main() {
  std::string text = "The quick brown fox. The lazy dog! the end, fox?";
  std::map<std::string, int> freq;
  std::istringstream in(text);
  std::string w;
  while (in >> w) {
    w.erase(std::remove_if(w.begin(), w.end(), [](unsigned char c) { return !std::isalpha(c); }), w.end());
    std::transform(w.begin(), w.end(), w.begin(), [](unsigned char c) { return std::tolower(c); });
    if (!w.empty()) ++freq[w];
  }
  std::vector<std::pair<std::string, int>> items(freq.begin(), freq.end());
  std::sort(items.begin(), items.end(), [](const auto& a, const auto& b) { return a.second != b.second ? a.second > b.second : a.first < b.first; });
  for (const auto& [word, n] : items) std::cout << word << ": " << n << "\n";
}
