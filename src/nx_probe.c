#include <inttypes.h>
#include <stdio.h>

int main(void)
{
    int local = 0;
    uintptr_t address = (uintptr_t)&local;
    char line[1024];
    FILE *maps = fopen("/proc/self/maps", "r");

    if (maps == NULL) {
        perror("/proc/self/maps");
        return 3;
    }

    /* Match the actual address against each mapping's half-open range. */
    while (fgets(line, sizeof line, maps)) {
        uintptr_t start, end;
        if (sscanf(line, "%" SCNxPTR "-%" SCNxPTR, &start, &end) == 2 &&
            start <= address && address < end) {
            printf("Local address: 0x%" PRIxPTR "\n%s", address, line);
            fclose(maps);
            return 0;
        }
    }
    fclose(maps);
    fputs("No mapping resolved the local address.\n", stderr);
    return 3;
}
