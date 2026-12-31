int main(){ std::function<int(int,int)> f = std::plus<int>(); std::cout << f(2, 3); return 0; }
