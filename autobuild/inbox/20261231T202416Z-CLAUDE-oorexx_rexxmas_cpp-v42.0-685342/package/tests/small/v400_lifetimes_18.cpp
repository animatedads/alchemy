 #include <forward_list>
int main(){ std::forward_list<std::pair<int,int>> f{{1,2},{3,4}}; std::cout << f.front().second << '\n'; std::forward_list<std::string> g{"a","bb"}; std::cout << g.begin()->size() << '\n'; return 0; }
