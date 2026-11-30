#include <stdio.h>

/* Intentionally unsafe course fixture. Never use with untrusted input. */
int main(void)
{
    char buffer[16];

    if (scanf("%s", buffer) != 1) {
        fputs("No input.\n", stderr);
        return 1;
    }

    printf("Copied input: %s\n", buffer);
    return 0;
}
