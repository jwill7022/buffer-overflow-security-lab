# guide

C gives programs direct control over objects in memory. GCC compiles C source into machine code. The stack typically holds temporary objects and data associated with active functions. A buffer is a region reserved to store bytes. In this project the local buffer has 16 slots. Slots 0 through 14 can hold input, and slot 15 can hold the terminating zero byte when the line reaches its maximum length.

A buffer overflow is an access beyond the object's capacity. With an unchecked write, the extra bytes can overwrite nearby data and undermine program integrity or stability. Menu option 1 draws a 16-byte buffer next to two example data cells. A hypothetical copy of 17 text bytes plus the terminator would attempt two writes outside the buffer. The before-and-after diagram uses text labels to show the possible consequence. The actual layout of a C program can differ. AddressSanitizer instruments compiled code and checks memory accesses while the program runs. In this lab, its evidence comes from the patched build.

The patched program uses `getchar()`, where the return type is `int` so it can represent each possible input byte as well as EOF. The loop checks space before writing. A newline ends the line, and EOF after a partial line also ends it. A blank line is an empty string. Immediate EOF means no line was supplied. An embedded NUL is rejected because C string functions interpret it as the end of the string. Lengths count bytes, so one Unicode character may use several bytes.

Menu option 8 runs a separate intentionally unsafe fixture using an unchecked `%s` conversion into a 16-byte local array. It sends the same oversized text input to the patched program, an unprotected build, and a stack-protected build. This is a local crash and canary demonstration only; it does not overwrite the return address with a chosen value. The vulnerable binary is for this isolated lab only. `LAB_OVERFLOW_BYTES` sets the input length (17–4096, default 128). The proposal references an assignment seed script, but that script and its formula are not present in this repository; use the course-provided value when available.

A stack canary is a compiler-inserted guard. The function saves it and checks it before returning. A mismatch can call a failure handler and terminate the process. The lab uses `objdump` to inspect that path in the protected function and look for its absence in an otherwise identical compiler control. Runtime guard detection remains unverified.

DEP is a general term for preventing execution from memory marked as data. Linux NX verification here uses the ELF program header to inspect the executable's stack request. `RW` means readable and writable. `E` indicates execute permission. The runtime probe locates its local variable in `/proc/self/maps`. A row with `rw-p` describes a readable, writable, private mapping with execute permission absent. The test measures permissions and leaves instruction execution untested.

A memory address identifies a location in a process's virtual address space. ASLR changes the placement of regions between fresh program launches. Linux `randomize_va_space` reports 0 for disabled, 1 for partial, and 2 for additional heap randomization. A position-independent executable (PIE) can run at changing code base addresses. A conventional non-PIE executable ordinarily uses a fixed location for its own code while other regions may still vary. The probe samples each executable in ten new processes and uses `readelf -h` to check its ELF type. Results describe those samples only.

## Terminal commands

- `make` builds the executables in `build/`.
- `./run_lab.sh` runs the menu. `bash run_lab.sh` is an equivalent launch command.
- `make test` runs all checks and prints a summary derived from their outcomes.
- `make clean` removes compiled binaries.
- `cat evidence/logs/all-summary.log` displays the saved full-suite summary.

An automated check compares an observation against an explicit expectation. PASS means that observation matched. FAIL means it did not. SKIPPED means a test or dependency was unavailable. UNVERIFIED indicates insufficient evidence for a conclusion.
