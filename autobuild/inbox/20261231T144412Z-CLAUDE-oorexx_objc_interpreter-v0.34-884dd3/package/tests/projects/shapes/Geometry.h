typedef struct { double w, h; } Dim;
NS_INLINE Dim DimMake(double w, double h) { Dim d; d.w = w; d.h = h; return d; }
static const double kPi = 3.14159265358979;
#define SQ(x) ((x) * (x))
