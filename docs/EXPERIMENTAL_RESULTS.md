# Experimental results

## Earlier Ubuntu WSL2 rerun

The archived baseline under `evidence/logs/baseline-ubuntu/` was recorded on Ubuntu WSL2 x86_64 with GCC 15.2.0. It recorded 17 checks, 15 passed, 0 failed, 1 skipped, and 1 unverified before the runtime comparison was added. The menu smoke test exercised invalid input, the simulation, saved-summary display, and exit. [Baseline summary](../evidence/logs/baseline-ubuntu/all-summary.log) · [Menu transcript](../evidence/logs/menu-smoke.log)

| Check | Observed evidence |
| --- | --- |
| Bounds checks | All nine cases matched the expected output and exit status, including normal input, empty input, the length limit, oversize, EOF variants, and embedded NUL. Eight cases used AddressSanitizer. [Bounds transcript](../evidence/logs/bounds.log) |
| Canary compiler insertion | Only the protected build's `main` referenced `__stack_chk_fail`. Runtime corruption detection remains unverified. [Canary transcript](../evidence/logs/canary.log) |
| NX ELF configuration | The executable's `GNU_STACK` row requested `RW`, with execute permission absent. [ELF output](../evidence/logs/nx-elf.txt) |
| NX runtime permissions | The live mapping containing the probe's local variable was `rw-p`. Direct execution from that mapping remains untested. [Runtime mapping](../evidence/logs/nx-runtime.txt) |
| ASLR policy and address samples | Linux reported `randomize_va_space=2`. Ten PIE launches yielded ten distinct stack and ten distinct code addresses. The ten non-PIE launches shared one code address. The ELF types matched the two builds. Heap placement and entropy remain unmeasured. [ASLR transcript](../evidence/logs/aslr.log) |
| Overflow failure case | The labeled diagram showed two hypothetical writes outside a 16-byte buffer. The actual overflow reproduction row is SKIPPED. [Simulation transcript](../evidence/logs/overflow.log) |

## Current Ubuntu WSL2 run

The current full run used Ubuntu 24.04, GCC 13.3.0, and WSL2 x86_64. It recorded **20 checks, 18 passed, 0 failed, 1 skipped, and 1 unverified**. The skipped item is the memory-safe diagram's actual overflow reproduction. Runtime canary detection passed in the isolated comparison. The unverified item is a controlled return-address hijack, which this lab does not attempt.

For the same 128-byte input, `build/patched` rejected the line with exit 2. `build/vulnerable-off` crashed with exit 139 (SIGSEGV). `build/vulnerable-protected` aborted with exit 134 and printed `*** stack smashing detected ***`. These observations support that this build's stack canary detected the overwrite. They do not establish a chosen control-flow destination. The full summary is [all-summary.log](../evidence/logs/all-summary.log); the detailed comparison is [attack.log](../evidence/logs/attack.log), with individual outputs in `attack-patched.txt`, `attack-vulnerable-off.txt`, and `attack-vulnerable-protected.txt`.

## Isolated overflow comparison

Run `bash tests/check.sh attack` or select menu option 8. The harness builds `vulnerable-off` with stack protection disabled and an executable-stack request, plus `vulnerable-protected` with stack protection enabled and a non-executable-stack request. It sends the same oversized text input to both and to the patched program, then records outputs and exit statuses. The unprotected case is a crash check, not proof of a controlled address or return-address hijack. Results depend on compiler and runtime behavior and should be regenerated on the target environment. The assignment's seed script is not included; the default input is 128 bytes and can be changed with `LAB_OVERFLOW_BYTES`.

For the course report, bounds-checked input is the primary mechanism. Stack canaries and NX are the two supporting mechanisms. ASLR measurements are supplemental context and are not presented as a third supporting mechanism.

Original logs are archived under `evidence/logs/baseline-ubuntu/`. New runs reuse the current log names in `evidence/logs/`. In VS Code, enlarge the terminal and capture the actual terminal region for each experiment under `evidence/screenshots/`. Record the environment and date with the screenshots.
