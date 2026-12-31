 int sub(int a, int b) { return a - b; }
int main(){ std::cout << std::bind_front(sub, 10)(3) << std::bind_front(&sub, 10, 4)() << '\n'; return 0; }
