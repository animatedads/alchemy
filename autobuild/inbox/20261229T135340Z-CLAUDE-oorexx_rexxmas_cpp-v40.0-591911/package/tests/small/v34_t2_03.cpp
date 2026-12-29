int main(){ char b[4]; int n=snprintf(b,sizeof b,"%s","abcdef"); std::cout<<"["<<b<<"]"<<n; return 0; }
