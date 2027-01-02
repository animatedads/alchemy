#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <functional>
#include <numeric>
#include <optional>
#include <cmath>
enum class Color { Red, Green, Blue };
const char* name(Color c) { switch (c) { case Color::Red: return "red"; case Color::Green: return "green"; default: return "other"; } }
int main() { for (Color c : {Color::Red, Color::Green, Color::Blue}) std::cout << name(c) << static_cast<int>(c) << " "; std::cout << "\n"; return 0; }
