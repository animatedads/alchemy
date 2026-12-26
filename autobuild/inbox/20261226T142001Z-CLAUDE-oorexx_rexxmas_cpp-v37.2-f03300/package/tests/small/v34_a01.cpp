int main(){ int a[3]={1,2,3}; auto p=a; *p=5; auto q=a+1; *q=6; std::cout<<a[0]<<a[1]<<sizeof(p)<<(q-p); return 0; }
