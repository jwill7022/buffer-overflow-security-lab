#include <stdio.h>

int main(void)
{
    /* Demonstration capacity includes one byte for the string terminator. */
    char buffer[16];
    size_t length = 0;
    int byte;

    /* Read one byte at a time so EOF, newline and embedded NUL stay distinct. */
    while ((byte = getchar()) != EOF && byte != '\n') {
        if (length == sizeof buffer - 1) {
            fputs("Rejected: line exceeds 15 bytes.\n", stderr);
            return 2;
        }
        if (byte == '\0') {
            fputs("Rejected: embedded NUL.\n", stderr);
            return 2;
        }
        buffer[length++] = (char)byte;
    }

    if (ferror(stdin)) {
        fputs("Input read failed.\n", stderr);
        return 1;
    }
    if (byte == EOF && length == 0) {
        puts("No input (EOF).");
        return 0;
    }

    buffer[length] = '\0';
    printf("Accepted: %s\n", buffer);
    return 0;
}
