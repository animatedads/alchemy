#include <algorithm>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <string>
#include <vector>
using namespace std;
struct Entry { string name; long long sum; };
static void print(const string& n, long long c) {
    const char* sign = c < 0 ? "-" : "";
    if (c < 0) c = -c;
    printf("%s %s%lld.%02lld\n", n.c_str(), sign, c / 100, c % 100);
}
int main() {
    vector<Entry> v; string line; int no = 0; long long total = 0;
    while (getline(cin, line)) {
        ++no;
        if (line == "") continue;
        size_t sp = line.find(' ');
        if (sp == string::npos || sp == 0) { cout << "bad line " << no << endl; return 2; }
        string name = line.substr(0, sp), amt = line.substr(line.find_first_not_of(' ', sp));
        if (sp > 20 || name.find_first_not_of("abcdefghijklmnopqrstuvwxyz") != string::npos) { cout << "bad line " << no << endl; return 2; }
        bool neg = amt[0] == '-'; if (neg) amt.erase(0, 1);
        size_t dot = amt.find('.');
        string whole = amt.substr(0, dot), frac = dot == string::npos ? "00" : amt.substr(dot + 1);
        if (whole.empty() || frac.size() != 2 || (whole + frac).find_first_not_of("0123456789") != string::npos) { cout << "bad line " << no << endl; return 2; }
        long long c = stoll(whole) * 100 + stoi(frac); if (neg) c = -c;
        auto it = find_if(v.begin(), v.end(), [&](const Entry& e) { return e.name == name; });
        if (it == v.end()) v.push_back({name, c}); else it->sum += c;
        total += c;
    }
    sort(v.begin(), v.end(), [](const Entry& a, const Entry& b) { return a.name < b.name; });
    for (auto& e : v) print(e.name, e.sum);
    print("total", total);
}
