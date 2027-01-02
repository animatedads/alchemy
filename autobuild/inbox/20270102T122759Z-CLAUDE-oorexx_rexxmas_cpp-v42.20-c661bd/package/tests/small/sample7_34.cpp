int main(){ std::vector<int> v{1}; v.push_back(2); int& r = v[0]; r = 5; v = {8, 9}; std::cout << v[0]; return 0; }
