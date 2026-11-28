# AI usage disclosure

We used ChatGPT and Codex to assist with C programming, troubleshooting, debugging errors, and improving the implementation. Codex generated initial versions of the C programs, Makefile, Bash menu and checks, and documentation. It also helped clarify terminal output, rebuild the executables, rerun the Ubuntu WSL2 checks, and prepare the README for sharing.

The initial explanation of the buffer overflow failure case in menu option 1 was too brief to show what could happen beyond the buffer. We used a targeted Codex prompt to turn it into a readable, memory-safe simulation. The diagram shows how oversized input could affect adjacent memory without writing outside a real buffer.

We developed the project through a combination of AI-assisted programming, our own technical knowledge, hands-on testing, and evaluation of the experimental results. Our group reported a full Ubuntu WSL2 run. Codex rebuilt and reran the suite after updating the simulation and terminal messages. Both runs recorded 17 checks, 15 passes, zero failures, one skip, and one unverified result. [Ubuntu results and evidence](EXPERIMENTAL_RESULTS.md)

## Relevant prompts

- **Targeted option 1 update.** “Improve the buffer overflow failure-case demonstration using a meaningful, memory-safe educational simulation. Visually demonstrate the buffer capacity, input length, attempted out-of-bounds writes, and potential corruption of adjacent memory. Clearly label simulated behavior and distinguish it from actual memory corruption.”
- **Documentation.** Follow-up prompts asked Codex to document the verified Ubuntu results.