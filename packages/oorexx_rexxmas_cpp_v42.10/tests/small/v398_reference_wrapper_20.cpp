int main(){ int x = 1; std::deque<std::reference_wrapper<int>> d; d.push_back(x); d.emplace_back(x); d.front().get()--; std::cout << x << d.size(); return 0; }
