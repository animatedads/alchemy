 
int main(){ int a[]={5,3,1}; std::sort(a,a+3); std::cout<<a[0]<<*(a+2)<<std::end(a)-std::begin(a); int b[2][3]={{1,2,3},{4}}; std::cout<<b[1][0]<<b[1][2]<<sizeof(b)/sizeof(b[0]); int* p=&b[0][0]; std::cout<<p[2]; return 0; }
