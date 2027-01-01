 struct R { char a; int b; char c; double d; };
int main(){ std::cout << offsetof(R, a) << offsetof(R, b) << offsetof(R, c) << offsetof(R, d) << sizeof(R); return 0; }
