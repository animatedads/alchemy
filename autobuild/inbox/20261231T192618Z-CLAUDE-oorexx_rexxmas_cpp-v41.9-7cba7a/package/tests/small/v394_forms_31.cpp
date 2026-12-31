int main(){ std::vector<int> t{1,2,3,4}; auto b = std::span(t); std::cout << b.size(); return 0; }
