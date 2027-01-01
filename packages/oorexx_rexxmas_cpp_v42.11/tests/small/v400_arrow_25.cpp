 #include <optional>
int main(){ std::vector<std::optional<int>> v{1, std::nullopt, 3}; int s = 0; for (auto it = v.begin(); it != v.end(); ++it) if (it->has_value()) s += it->value(); std::cout << s << v.begin()->value_or(9) << (v.begin() + 1)->value_or(9) << '\n'; return 0; }
