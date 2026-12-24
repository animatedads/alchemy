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
struct C{static int n; C(){n++;} ~C(){n--;}}; int C::n=0; int main(){C a; {C b; cout<<C::n;} cout<<C::n; return 0;}
