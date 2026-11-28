# Experimental results

## Ubuntu WSL2 rerun

All six executables rebuilt on Ubuntu WSL2 x86_64 with GCC 15.2.0. The updated suite recorded **17 checks, 15 passed, 0 failed, 1 skipped, and 1 unverified**. This matches the earlier Ubuntu run. The menu smoke test exercised invalid input, the simulation, saved-summary display, and exit. [Rebuild transcript](../evidence/logs/rebuild.log) · [Full summary](../evidence/logs/all-summary.log) · [Menu transcript](../evidence/logs/menu-smoke.log) · [Baseline summary](../evidence/logs/baseline-ubuntu/all-summary.log)

| Check | Observed evidence |
| --- | --- |
| Bounds checks | All nine cases matched the expected output and exit status, including normal input, empty input, the length limit, oversize, EOF variants, and embedded NUL. Eight cases used AddressSanitizer. [Bounds transcript](../evidence/logs/bounds.log) |
| Canary compiler insertion | Only the protected build's `main` referenced `__stack_chk_fail`. Runtime corruption detection remains unverified. [Canary transcript](../evidence/logs/canary.log) |
| NX ELF configuration | The executable's `GNU_STACK` row requested `RW`, with execute permission absent. [ELF output](../evidence/logs/nx-elf.txt) |
| NX runtime permissions | The live mapping containing the probe's local variable was `rw-p`. Direct execution from that mapping remains untested. [Runtime mapping](../evidence/logs/nx-runtime.txt) |
| ASLR policy and address samples | Linux reported `randomize_va_space=2`. Ten PIE launches yielded ten distinct stack and ten distinct code addresses. The ten non-PIE launches shared one code address. The ELF types matched the two builds. Heap placement and entropy remain unmeasured. [ASLR transcript](../evidence/logs/aslr.log) |
| Overflow failure case | The labeled diagram showed two hypothetical writes outside a 16-byte buffer. The actual overflow reproduction row is SKIPPED. [Simulation transcript](../evidence/logs/overflow.log) |

Original logs are archived under `evidence/logs/baseline-ubuntu/`. New runs reuse the current log names in `evidence/logs/`. In VS Code, enlarge the terminal and capture the actual terminal region for each experiment under `evidence/screenshots/`. Record the environment and date with the screenshots.
