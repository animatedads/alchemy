int main(){ std::vector<int> v{1,2,3}; for (int& x : v) x *= 2; int* p = &v[1]; *p = 7; std::cout << v[0] << v[1] << v[2]; return 0; }
