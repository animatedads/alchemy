 #include <vector>
int main(){ std::vector<std::vector<int>> g(2); g.begin()->push_back(1); g.rbegin()->assign(3, 7); auto row = g.begin() + 1; std::cout << row->size() << row->at(2) << g.begin()->empty() << row->back() << '\n'; std::deque<std::string> d{"a"}; d.begin()->append("b"); std::cout << d.front() << d.begin()->c_str() << '\n'; return 0; }
