int main(){ std::unique_ptr<int[]> a(new int[4]); a[2]=5; std::cout<<a[2]; return 0; }
