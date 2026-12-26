 
int main(){ int n = 0; bool b = (n++ > 0) && (n++ > 0); bool c = (n++ > 0) || (n++ > 0); std::cout<<n<<b<<c; int i = 5; int j = i++ + 1; std::cout<<(i > j); int arr[3] = {0}; int idx = 0; arr[idx] = idx + 1; std::cout<<arr[0]<<(true ? 1 : throw 1)<<(n > 100 ? throw std::runtime_error("x") : 2); return 0; }
