#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <optional>
#include <functional>
#include <numeric>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <sstream>
#include <bitset>
#include <variant>
using namespace std;
int f(int){return 1;} int f(double){return 2;} int f(const char*){return 3;} int f(bool){return 4;} int main(){cout<<f(1)<<f(1.0)<<f("a")<<f(true)<<f(0L==0L); return 0;}
