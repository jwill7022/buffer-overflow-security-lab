# AI usage disclosure

We used ChatGPT and Codex to assist with C programming, troubleshooting, debugging errors, and improving the implementation. Codex generated initial versions of the C programs, Makefile, Bash menu and checks, and documentation. It also helped clarify terminal output, rebuild the executables, rerun Ubuntu WSL2 checks, add an isolated overflow/canary comparison, and update the README and results report.

The initial explanation of the buffer overflow failure case in menu option 1 was too brief to show what could happen beyond the buffer. We used a targeted Codex prompt to turn it into a readable, memory-safe simulation. The diagram shows how oversized input could affect adjacent memory without writing outside a real buffer.

We developed the project through a combination of AI-assisted programming, our own technical knowledge, hands-on testing, and evaluation of the experimental results. The current Codex-run full suite used Ubuntu 24.04 / GCC 13.3.0 under WSL2 and recorded 21 checks: 18 passed, 0 failed, 1 skipped, and 2 unverified. The team must review the code and logs and identify in the final report which security logic each student personally inspected, changed, or verified. [Current results and evidence](EXPERIMENTAL_RESULTS.md)

## Relevant prompts

- **Targeted option 1 update.** “Improve the buffer overflow failure-case demonstration using a meaningful, memory-safe educational simulation. Visually demonstrate the buffer capacity, input length, attempted out-of-bounds writes, and potential corruption of adjacent memory. Clearly label simulated behavior and distinguish it from actual memory corruption.”
- **Implementation and comparison.** Requests asked Codex to implement the proposal's remaining repo work and then align the project with the course project requirements. Codex added the unchecked input fixture, comparison builds and harness, ran the Ubuntu WSL2 suite, and updated the documentation and report draft.
- **Documentation.** Follow-up prompts asked Codex to document the verified Ubuntu results.

## Student review required

Before submission, the group should replace this note with an accurate account of who reviewed or changed the security logic, what they personally verified, and what they learned. AI assistance and test results do not substitute for student understanding or defense of the implementation.
