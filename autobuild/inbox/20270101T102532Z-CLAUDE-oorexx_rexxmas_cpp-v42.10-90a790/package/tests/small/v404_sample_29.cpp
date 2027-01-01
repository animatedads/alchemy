 enum class Color : unsigned char { Red, Green = 5, Blue };
int main(){ Color c = Color::Green; switch (c) { case Color::Red: std::cout << 'r'; break; case Color::Green: std::cout << 'g'; [[fallthrough]]; default: std::cout << 'd'; } std::cout << static_cast<int>(c) << (c < Color::Blue) << sizeof(Color) << '\n'; return 0; }
