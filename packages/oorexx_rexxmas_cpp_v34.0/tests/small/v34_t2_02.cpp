int main(){ char b[20]; int n=snprintf(b,sizeof b,"%d-%s",3,"x"); std::cout<<"["<<b<<"]"<<n; return 0; }
