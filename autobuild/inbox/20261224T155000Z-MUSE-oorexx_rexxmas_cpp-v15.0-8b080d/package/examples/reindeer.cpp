#include <iostream>
#include <string>
#include <vector>
class Reindeer {
public:
    std::string name;
    int speed;
    Reindeer(std::string n, int s) { name = n; speed = s; }
    int distance(int hours) { return speed * hours; }
};
int main() {
    std::vector<Reindeer> team;
    team.push_back(Reindeer("Dasher", 42));
    team.push_back(Reindeer("Dancer", 40));
    for (Reindeer r : team) {
        std::cout << r.name << " flies " << r.distance(3) << " leagues" << std::endl;
    }
    return 0;
}
