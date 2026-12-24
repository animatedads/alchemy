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
struct E:runtime_error{E():runtime_error("bad"){}}; int main(){try{throw E();}catch(const exception&e){cout<<e.what();} try{vector<int> v(2); v.at(5);}catch(out_of_range&){cout<<"oor";} return 0;}
