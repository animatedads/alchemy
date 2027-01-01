#include <iostream>
#include <string>
#include <vector>
class Logger { public: virtual void log(const std::string& m) { std::cout << "[" << prefix() << "] " << m << "\n"; } virtual ~Logger() { std::cout << "~Logger\n"; } protected: virtual std::string prefix() const { return "base"; } };
class TimedLogger : public Logger { int t = 0; public: void log(const std::string& m) override { ++t; Logger::log(m + "@" + std::to_string(t)); } ~TimedLogger() override { std::cout << "~Timed" << t << "\n"; } protected: std::string prefix() const override { return "timed"; } };
class Service { Logger& lg; std::string name; public: Service(Logger& l, std::string n) : lg(l), name(std::move(n)) { lg.log(name + " up"); } Service(const Service&) = delete; ~Service() { lg.log(name + " down"); } void work() const { lg.log(name + " works"); } };
struct Animal { virtual std::string speak() const = 0; virtual ~Animal() = default; Animal* self() { return this; } };
struct Dog : Animal { std::string speak() const override { return "woof"; } }; struct Puppy : Dog { std::string speak() const override { return "small " + Dog::speak(); } };
void intro(const Animal& a) { std::cout << a.speak() << "\n"; }
int main() { TimedLogger tl; { Service a(tl, "db"); Service b(tl, "web"); b.work(); a.work(); } Puppy p; Dog d; intro(p); intro(d); intro(*p.self()); Animal* v[] = {&p, &d}; for (Animal* a : v) std::cout << a->speak().size() << ' '; std::cout << "\n"; }
