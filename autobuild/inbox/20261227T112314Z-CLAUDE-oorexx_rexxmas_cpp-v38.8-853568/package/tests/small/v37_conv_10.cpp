 
int main(){ int x = 5; int y = (x++, x * 2); int z = x > 5 ? x : y; (x > 0 ? x : y) = 0; int w = x = y = 3; std::cout<<x<<y<<z<<w<<(1, 2, 3)<<sizeof(x++)<<x; int k = 10; k += k++ * 0 + 1; std::cout<<(k > 10); return 0; }
