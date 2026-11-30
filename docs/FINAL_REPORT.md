# Buffer Overflow Security Lab

**ITIS 3200 · Security Mechanisms in Practice**  
**Group members:** [Add names]  
**Submission date:** [Add date]

## 1. System and threat model

This project studies a small C command-line program that reads a line from standard input. The normal version accepts at most 15 input bytes in a 16-byte local array and reserves the last byte for the terminating NUL. A separate fixture intentionally uses an unchecked string conversion to show what can happen when input length is not constrained.

The users are the program operator and students examining the lab. The assets are the integrity of the process's control and data state, and its availability. We assume a local attacker can run the program and supply arbitrary standard input, but has no privileged access. The threat is that oversized input writes beyond a stack buffer, corrupting nearby state and possibly causing a crash or other unintended behavior. This project does not attempt to obtain a shell or access another user's system.

The vulnerable program is an intentionally unsafe teaching fixture. It is separate from the normal program and should only be built and run in the course lab environment. The attack comparison uses a plain 128-byte text line by default. The course proposal mentions a registration-number seed script, but that script and its formula were not present in the repository; therefore these results are not based on a seed-derived offset.

## 2. Mechanism design and justification

Bounds-checked input is the primary mechanism. Stack canaries and non-executable stack permissions are the two supporting mechanisms. Address space layout randomization (ASLR) is measured as supplemental context rather than counted as a third supporting mechanism.

| Mechanism | Threat addressed and use in this lab | Security property and limits |
| --- | --- | --- |
| **Primary: bounds-checked input** | Prevents an input line from writing beyond the destination array. `src/patched.c` reads one byte at a time, checks capacity before each store, and rejects an overlong line. | Preserves memory safety for the tested input path by ensuring writes stay within the array. It is the direct fix for this bug. The checks cover the test cases shown; they are not a proof about every possible program path. |
| **Supporting: stack canary** | Detects corruption of a stack guard before the protected function returns. The vulnerable fixture is compiled once without stack protection and once with `-fstack-protector-all`. | Provides detection and process termination when the guard is overwritten. It does not prevent the out-of-bounds write and does not protect every kind of object or corruption. |
| **Supporting: NX stack** | Prevents execution of instructions from a stack mapping that lacks execute permission. The probe checks the executable's `GNU_STACK` permissions and the live mapping for a local variable. | Supports non-execution of stack data. The project verifies requested and observed permissions; it does not attempt to execute instructions from the stack. NX does not prevent the memory overwrite itself. |
| **Supplemental: ASLR observation** | Samples stack and code addresses across fresh launches, comparing PIE and non-PIE executables. | Demonstrates address variation in the sampled runs. It is not a substitute for bounds checks and does not establish an entropy measurement or test a specific exploit. |

The bounds check is the primary choice because it removes the unsafe write at its source. Canaries and NX are useful layers when a programming error remains, but they do not repair that error. Keeping the mechanisms' roles distinct avoids claiming that a mitigation prevents more than the evidence shows.

## 3. Failure case and demonstration

The lab includes two complementary demonstrations. Menu option 1 is a memory-safe simulation: it draws a 16-byte buffer, shows a hypothetical 17-byte input plus terminator, and labels the two writes that would extend beyond the buffer. It does not perform an invalid memory access. The separate vulnerable fixture provides runtime evidence using an unchecked `%s` conversion into a 16-byte stack array.

The full comparison sent the same 128-byte line to three builds. The patched program rejected the line with exit status 2. The vulnerable build without stack protection crashed with exit status 139 (SIGSEGV). The vulnerable build with stack protection aborted with exit status 134 and printed `*** stack smashing detected ***`. This observed failure shows the unchecked write can disrupt execution and that the canary detected the overwrite in this build.

The unprotected crash is not a demonstration of a chosen return address or controlled control-flow destination. The lab does not construct a return-address payload. A predictable crash is evidence of a failure, but not proof that an attacker can reliably redirect execution. The proposal's stronger control-flow objective therefore remains unverified.

## 4. Experimental method and results

The programs and probes were built and run in Ubuntu 24.04 under WSL2 on x86_64 with GCC 13.3.0. The full suite recorded 20 checks: 18 passed, none failed, one skipped, and one unverified. The skipped item is the actual-overflow reproduction row in the memory-safe simulation. The unverified item is a controlled return-address hijack.

All nine safe-input cases passed, covering normal, empty, maximum-length, oversized, EOF, and embedded-NUL input. In the runtime comparison, the patched input rejection, unprotected crash, and protected canary abort all matched their expected observations. Disassembly also showed `__stack_chk_fail` in the protected safe build and not in its compiler control. The NX executable requested `RW` stack permissions and the live stack mapping was `rw-p`. Linux reported `randomize_va_space=2`; ten PIE runs produced ten distinct stack and code addresses, while ten non-PIE runs shared one code address.

To reproduce the full run from the repository root, use:

```bash
make test
```

To run only the overflow comparison, use:

```bash
bash tests/check.sh attack
```

The input length defaults to 128 and can be set with `LAB_OVERFLOW_BYTES`. The full summary and detailed outputs are saved under `evidence/logs/`. Earlier Ubuntu WSL2 runs are archived in `evidence/logs/baseline-ubuntu/`.

## 5. Limitations and conclusion

These experiments describe one compiler, operating environment, and set of inputs. The canary result demonstrates runtime detection for the tested overwrite, not universal protection. The NX test checks permissions, not instruction execution. The ASLR test samples addresses but does not measure randomness or heap placement. The comparison demonstrates a crash and a canary abort, not return-address control. The seed-derived offset requested in the proposal could not be applied because the course seed script was unavailable.

The lab supports the conclusion that bounds-checked input directly prevents this tested overflow, while compiler and operating-system mitigations can limit consequences when the bug remains. A defense should use the direct fix and treat supporting mechanisms as additional protection.

## References

- Course handout, *Course Project: Security Mechanisms in Practice*.
- Project proposal, *Buffer-Overflow Patch and Compiler-Mitigation Verification*.
- Repository implementation and experimental records linked above.

## Appendix A: AI use

ChatGPT and Codex assisted with C code, the Makefile, the Bash menu and checks, troubleshooting, and documentation. Prompts included: “Improve the buffer overflow failure-case demonstration using a meaningful, memory-safe educational simulation”; “Compare this proposal to the current files in this repo. What else needs to be implemented and how will I do so”; “Would you be able to implement that for me?”; and “do the things you think i do not personally need to take care of.” Codex added the isolated unchecked-input fixture and comparison harness, ran the Ubuntu WSL2 suite, and drafted this report.

The observed test outputs and compiler/runtime behavior are recorded in the repository logs. The group must review the security logic and identify accurately which parts each student changed, inspected, or verified. **Complete before submission:** [Describe each student's review or changes and explain how the team verified its understanding. Do not claim AI-generated work as student-verified until a student has checked it.]

AddressSanitizer (ASan) is a compiler instrumentation tool used for the patched input checks. It adds runtime checks around memory accesses and reports certain invalid accesses, such as out-of-bounds reads or writes. ASan helps detect bugs during testing; it is not a replacement for bounds checks in a released program and does not prove the absence of bugs when a test run is clean.
