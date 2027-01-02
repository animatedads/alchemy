/* wages.c - a small payroll module with the usual leftovers in it */
#include <stdio.h>
#define TRACE 0

static int rate(int grade) {
    switch (grade) {
    case 1: return 10;
    case 2: return 15;
    case 9: return 0;
    default: return 12;
    }
}

static int round_old(int pence) { return (pence + 5) / 10 * 10; }

static int tax_1998(int gross) { return round_old(gross * 23 / 100); }

static int bonus(int hours, int days) { return hours * 100 / days; }

int pay(int hours, int grade, int days) {
    int gross = hours * rate(grade);
    if (TRACE) printf("gross %d\n", gross);
    if (hours > 60) {
        gross = gross + bonus(hours, days - 5);
    }
    if (gross < 0) {
        printf("negative pay\n");
        return 0;
    }
    return gross;
    printf("done\n");
}

int main(void) {
    int hours, grade;
    while (scanf("%d %d", &hours, &grade) == 2)
        printf("%d\n", pay(hours, grade, 5));
    return 0;
}
