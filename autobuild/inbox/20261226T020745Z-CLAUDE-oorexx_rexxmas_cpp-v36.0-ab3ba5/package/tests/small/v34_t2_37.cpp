 enum class Color{Red,Green,Blue};
int main(){ Color c=static_cast<Color>(2); std::cout<<(c==Color::Blue)<<static_cast<int>(c); int i=1; Color d=static_cast<Color>(i); switch(d){case Color::Green: std::cout<<"g";break; default: std::cout<<"?";} return 0; }
