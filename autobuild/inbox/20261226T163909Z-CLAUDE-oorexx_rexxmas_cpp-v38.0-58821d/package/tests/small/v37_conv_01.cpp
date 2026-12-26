 
int main(){ char c = 'a'; short s = 1; std::cout<<sizeof(c + c)<<sizeof(s + s)<<sizeof(c + 1L)<<sizeof(1 + 1.0f)<<sizeof(1.0f + 1.0)<<sizeof(true + true)<<sizeof('a')<<sizeof(+c)<<sizeof(1u + 1L)<<sizeof(1 ? 1 : 2.0); return 0; }
