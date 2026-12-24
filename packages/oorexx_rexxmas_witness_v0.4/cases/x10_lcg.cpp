#include <iostream>
#include <cstddef>
int main() { unsigned long s = 42; for (int i = 0; i < 3; i++) { s = s * 6364136223846793005ul + 1442695040888963407ul; std::cout << s << " "; } return 0; }
