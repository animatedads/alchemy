int main(){ std::optional<std::string> o(std::in_place, 3, 'x'); std::cout << *o; std::optional<std::pair<int,int>> p(std::in_place, 1, 2); std::cout << p->second; return 0; }
