int main(){ struct Q{char b[8];}; Q q; snprintf(q.b,sizeof(q.b),"%03d",7); std::cout<<q.b; return 0; }
