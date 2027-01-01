int main(){ int x = 3; { std::shared_ptr<int> s(&x, [](int*){}); *s = 4; } std::cout << x; x = 6; std::cout << x; return 0; }
