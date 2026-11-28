# Buffer Overflow Security Lab

ITIS 3200 · Security Mechanisms in Practice

## Project overview

This lab shows how a C program can safely handle a line of input when the caller controls its length and contents. It pairs a memory-safe overflow simulation with real tests of bounds checking, compiler-inserted canaries, non-executable stack permissions (NX), and address space layout randomization (ASLR).

## What we implemented

- **Overflow simulation.** A before-and-after diagram shows how 17 input bytes plus a terminator could extend beyond a 16-byte buffer and affect two neighboring cells. The simulation uses text labels. No actual memory corruption occurs.
- **Bounds-checked C program.** The program checks capacity before each write, accepts up to 15 input bytes, and reserves one byte for the string terminator. Nine automated checks cover normal input and boundary cases.
- **Stack canary inspection.** Disassembly shows a reference to the canary failure handler in the protected build and its absence in the control build.
- **Independent NX and ASLR checks.** One probe inspects stack permissions. Another samples addresses across separate process launches.

## Technologies used

C11, Bash, GCC, GNU Make, AddressSanitizer, GNU Binutils (`readelf` and `objdump`), and the Linux `/proc` filesystem. The recorded results are from Ubuntu on WSL2.

## Installation and execution

1. On Windows, install Ubuntu under WSL2 if needed. Open PowerShell as administrator and run `wsl --install -d Ubuntu`. Open Ubuntu and complete its first-run setup. [Microsoft WSL setup](https://learn.microsoft.com/en-us/windows/wsl/install)
2. Install VS Code and Microsoft’s WSL extension. [VS Code WSL guide](https://code.visualstudio.com/docs/remote/wsl)
3. In Ubuntu, install the build tools and Git.

   ```bash
   sudo apt update
   sudo apt install build-essential binutils git
   ```

4. On GitHub, open the repository, select **Code → HTTPS**, and copy the URL. In Ubuntu, type `git clone` followed by the copied URL. Enter the cloned folder and run `code .` to open it in VS Code.
5. In the VS Code Ubuntu terminal, build the lab, open the menu, and run the tests. Exit the menu with **0** before running `make test`.

   ```bash
   make
   bash run_lab.sh
   make test
   ```

## Terminal menu options

| Option | Action |
| --- | --- |
| 1 | Show the memory-safe overflow simulation. |
| 2 | Test accepted and rejected input. |
| 3 | Inspect compiler-inserted stack canaries. |
| 4 | Verify non-executable stack permissions. |
| 5 | Check address randomization across process launches. |
| 6 | Run all checks. |
| 7 | View the latest full summary. |
| 0 | Exit. |

## Experimental results

| Total checks | Passed | Failed | Skipped | Unverified |
| ---: | ---: | ---: | ---: | ---: |
| 17 | 15 | 0 | 1 | 1 |

All nine input checks passed. The skip was for actual overflow reproduction. Runtime canary detection remains unverified. [Saved Ubuntu results](evidence/logs/all-summary.log) · [Detailed results](docs/EXPERIMENTAL_RESULTS.md)

## How we addressed the TA’s feedback

The TA asked us to verify NX and ASLR independently of a canary abort. We used separate evidence for each:

- **NX:** The executable’s ELF `GNU_STACK` header requested `RW` permissions, and the running probe’s stack mapping showed `rw-p`. Both observations showed that execute permission was absent. [NX log](evidence/logs/nx.log)
- **ASLR:** Linux reported `randomize_va_space=2`. Ten position-independent executable (PIE) launches produced ten distinct stack addresses and ten distinct code addresses. The ten non-PIE launches shared one code address. [ASLR log](evidence/logs/aslr.log)

## AI assistance

We used ChatGPT and Codex to assist with C programming, troubleshooting, debugging, and improving the lab. A targeted Codex prompt helped turn the unclear option 1 explanation into the current memory-safe simulation. The work combined AI-assisted programming with our technical knowledge, hands-on testing, and evaluation of the results. [Academic AI disclosure](docs/AI_USAGE.md)

## Experimental limitations

The simulation illustrates a possible failure without causing memory corruption. The bounds results cover the tested inputs, and the canary check confirms compiler insertion only. NX verifies permissions. Direct execution enforcement was outside the test. The ASLR findings describe the observed Ubuntu launches and do not measure heap placement or the amount of randomness.
