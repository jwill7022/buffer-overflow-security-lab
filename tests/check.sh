#!/usr/bin/env bash
set -uo pipefail
export LC_ALL=C
cd -- "$(dirname -- "$0")/.." || exit 1
logs=evidence/logs
mkdir -p "$logs" || exit 1
selection=${1:-all}
case $selection in all|bounds|canary|nx|aslr|overflow|attack) ;; *) exit 2 ;; esac
results="$logs/$selection-results.tsv"
: > "$results" || exit 1

result() {
    printf '%s\t%s\n' "$1" "$2" >> "$results"
    printf '[%s] %s\n' "$2" "$1"
}

input_case() {
    local name=$1 input=$2 expected_status=$3 expected=$4 binary=$5 status=0
    local output="$logs/$name.txt"
    printf '%b' "$input" | "$binary" > "$output" 2>&1 || status=$?
    printf '  %-14s exit %s | ' "$name" "$status"
    cat "$output"
    if [[ $status == "$expected_status" && $(cat "$output") == "$expected" ]]; then
        result "$name" PASS
    else
        result "$name" FAIL
    fi
}

bounds() {
    echo 'The program holds up to 15 input bytes and reserves one byte for the string terminator.'
    echo 'We check the text and exit code for each case. Most cases run with AddressSanitizer (ASan).'
    echo 'Exit 0 means normal completion. Exit 2 means the input was rejected.'
    input_case plain-normal 'hello\n' 0 'Accepted: hello' build/patched
    input_case normal 'hello\n' 0 'Accepted: hello' build/patched-asan
    input_case empty '\n' 0 'Accepted: ' build/patched-asan
    input_case maximum 'abcdefghijklmno\n' 0 'Accepted: abcdefghijklmno' build/patched-asan
    input_case oversized 'abcdefghijklmnop\n' 2 'Rejected: line exceeds 15 bytes.' build/patched-asan
    input_case eof '' 0 'No input (EOF).' build/patched-asan
    input_case eof-line 'abcdefghijklmno' 0 'Accepted: abcdefghijklmno' build/patched-asan
    input_case eof-oversized 'abcdefghijklmnop' 2 'Rejected: line exceeds 15 bytes.' build/patched-asan
    input_case embedded-nul 'foo\0bar\n' 2 'Rejected: embedded NUL.' build/patched-asan
    echo 'A passing case matches both expectations and contains no ASan report.'
    echo 'These results cover the inputs shown.'
}

canary() {
    echo 'A stack canary is a guard value that the compiled function checks before it returns.'
    echo 'We inspect main in two builds of the same code. Only one enables the guard.'
    local protected="$logs/canary-protected.txt" control="$logs/canary-control.txt"
    if objdump -d --disassemble=main build/patched > "$protected" &&
       objdump -d --disassemble=main build/canary-off > "$control" &&
       grep -Eq '<main>:' "$protected" && grep -Eq '<main>:' "$control"; then
        grep '__stack_chk_fail' "$protected" || true
        if grep -q '__stack_chk_fail' "$protected" && ! grep -q '__stack_chk_fail' "$control"; then
            echo 'Only the protected build calls the guard failure handler from main.'
            result 'Canary compiler insertion' PASS
        else
            result 'Canary compiler insertion' FAIL
        fi
    else
        result 'Canary compiler insertion' UNVERIFIED
    fi
    if [[ $selection != all ]]; then
        result 'Canary runtime detection' UNVERIFIED
        echo 'The disassembly can verify compiler insertion. Run the full suite or attack check for runtime detection evidence.'
    else
        echo 'Runtime canary detection is covered by the isolated overflow comparison in this full-suite run.'
    fi
}

nx() {
    echo 'NX controls whether memory can hold executable instructions.'
    echo 'Check 1 reads GNU_STACK to see what permissions the executable requests.'
    local header mapping status=0
    if readelf -W -l build/nx_probe > "$logs/nx-elf.txt"; then
        header=$(awk '$1 == "GNU_STACK" {print}' "$logs/nx-elf.txt")
        printf '%s\n' "$header"
        if [[ -z $header ]]; then
            result 'NX ELF stack permissions' UNVERIFIED
        elif [[ $header =~ [[:space:]]RW[[:space:]]+0x[[:xdigit:]]+$ ]]; then
            result 'NX ELF stack permissions' PASS
        else
            result 'NX ELF stack permissions' FAIL
        fi
    else
        result 'NX ELF stack permissions' UNVERIFIED
    fi
    echo 'Check 2 uses the address of a local variable to find its live stack mapping.'
    build/nx_probe > "$logs/nx-runtime.txt" 2>&1 || status=$?
    cat "$logs/nx-runtime.txt"
    mapping=$(awk '$NF == "[stack]" {print $2}' "$logs/nx-runtime.txt")
    if [[ $status != 0 || -z $mapping ]]; then
        result 'NX runtime stack permissions' UNVERIFIED
    elif [[ $mapping == rw-p ]]; then
        result 'NX runtime stack permissions' PASS
    else
        result 'NX runtime stack permissions' FAIL
    fi
    echo 'ELF RW requests read and write access. In rw-p the dash means execute permission is absent.'
    echo 'These observations check permissions independently of canaries. Instruction execution remains untested.'
}

aslr() {
    echo 'Address Space Layout Randomization (ASLR) can move memory regions between launches.'
    echo 'We launch each build ten times and record the addresses of a local variable and main.'
    echo 'A position-independent executable (PIE) can load its own code at different addresses.'
    local setting mode i sample stack_count pie_count fixed_count
    if ! read -r setting < /proc/sys/kernel/randomize_va_space; then
        result 'ASLR system setting' SKIPPED
        result 'ASLR stack variation' UNVERIFIED
        result 'PIE versus non-PIE code' UNVERIFIED
        return
    fi
    echo "randomize_va_space=$setting (0 disabled, 1 partial, 2 includes heap randomization)"
    case $setting in
        1|2) result 'ASLR system setting' PASS ;;
        *) result 'ASLR system setting' FAIL ;;
    esac
    for mode in pie nopie; do
        printf '\n%s samples | process ID, stack address, code address\n' "$mode"
        : > "$logs/aslr-$mode.txt"
        for ((i=0; i<10; i++)); do
            if ! sample=$(build/aslr-"$mode") ||
               [[ ! $sample =~ ^[0-9]+\ 0x[[:xdigit:]]+\ 0x[[:xdigit:]]+$ ]]; then
                result 'ASLR stack variation' UNVERIFIED
                result 'PIE versus non-PIE code' UNVERIFIED
                return
            fi
            printf '%s\n' "$sample" | tee -a "$logs/aslr-$mode.txt"
        done
    done
    stack_count=$(cut -d ' ' -f 2 "$logs/aslr-pie.txt" | sort -u | wc -l)
    pie_count=$(cut -d ' ' -f 3 "$logs/aslr-pie.txt" | sort -u | wc -l)
    fixed_count=$(cut -d ' ' -f 3 "$logs/aslr-nopie.txt" | sort -u | wc -l)
    printf 'Distinct addresses | PIE stack %d, PIE code %d, non-PIE code %d\n' \
        "$stack_count" "$pie_count" "$fixed_count"
    if ((stack_count > 1)); then
        result 'ASLR stack variation' PASS
    else
        result 'ASLR stack variation' FAIL
    fi
    if readelf -h build/aslr-pie > "$logs/aslr-pie-elf.txt" &&
       readelf -h build/aslr-nopie > "$logs/aslr-nopie-elf.txt" &&
       grep -Eq 'Type:[[:space:]]+DYN' "$logs/aslr-pie-elf.txt" &&
       grep -Eq 'Type:[[:space:]]+EXEC' "$logs/aslr-nopie-elf.txt"; then
        if ((pie_count > 1 && fixed_count == 1)); then
            result 'PIE versus non-PIE code' PASS
        else
            result 'PIE versus non-PIE code' FAIL
        fi
    else
        result 'PIE versus non-PIE code' UNVERIFIED
    fi
    echo 'Stack and PIE code passes require observed variation. The non-PIE code comparison expects one address.'
    echo 'This checks the sampled runs independently of canaries. Heap placement and entropy remain unmeasured.'
}

overflow() {
    local input=ABCDEFGHIJKLMNOPQ capacity=16 index byte neighbor_before=OK neighbor_after

    echo '[SIMULATION] A diagram of an unchecked copy. All cells below are text labels.'
    printf 'Buffer capacity: %d bytes (15 text bytes plus a terminator).\n' "$capacity"
    printf 'Example input: %s (%d text bytes plus a terminator).\n\n' "$input" "${#input}"
    echo 'Modeled index | 0 through 15     | 16   17'
    echo 'Cell owner    | buffer           | adjacent data'
    printf 'Before copy   | ................ | %s    %s\n' "${neighbor_before:0:1}" "${neighbor_before:1:1}"

    # Render the hypothetical writes as text. Each Bash slice stays within input.
    neighbor_after=${input:capacity}
    printf 'After copy    | %s | %s    NUL\n\n' "${input:0:capacity}" "$neighbor_after"
    for ((index=capacity; index<=${#input}; index++)); do
        byte=NUL
        if ((index < ${#input})); then byte=${input:index:1}; fi
        printf '[SIMULATION] Attempted write at index %d (%s): outside the buffer.\n' "$index" "$byte"
    done
    echo 'The model shows adjacent data changing from O, K to Q, NUL.'
    echo 'Real memory layout depends on the compiled program. This diagram uses no invalid memory access.'
    echo 'In the patched program, the 16th text byte triggers rejection before it is stored.'
    result 'Intentional overflow reproduction' SKIPPED
}

attack() {
    local count=${LAB_OVERFLOW_BYTES:-128} input="$logs/overflow-input.txt"
    local status=0 output
    if [[ ! $count =~ ^[0-9]+$ ]] || ((count < 17 || count > 4096)); then
        echo 'LAB_OVERFLOW_BYTES must be an integer from 17 through 4096.'
        result 'Overflow fixture configuration' FAIL
        return
    fi
    # A plain oversized string exercises the intentionally unsafe fixture; it
    # does not contain an address, shellcode, or a code-reuse payload.
    head -c "$count" /dev/zero | tr '\0' A > "$input"
    printf '\n' >> "$input"
    echo "Using the same $count-byte input for each build. This is a crash/canary check, not a return-address hijack demonstration."

    output="$logs/attack-patched.txt"
    status=0
    build/patched < "$input" > "$output" 2>&1 || status=$?
    printf 'Patched exit %s | ' "$status"; cat "$output"
    if [[ $status == 2 ]] && grep -q 'Rejected: line exceeds 15 bytes.' "$output"; then
        result 'Same input against patched program' PASS
    else
        result 'Same input against patched program' FAIL
    fi

    output="$logs/attack-vulnerable-off.txt"
    status=0
    build/vulnerable-off < "$input" > "$output" 2>&1 || status=$?
    printf 'Unprotected vulnerable exit %s | ' "$status"; cat "$output"
    if ((status >= 128 && status <= 255)); then
        result 'Unprotected vulnerable fixture crashes' PASS
    else
        result 'Unprotected vulnerable fixture crashes' FAIL
    fi

    output="$logs/attack-vulnerable-protected.txt"
    status=0
    build/vulnerable-protected < "$input" > "$output" 2>&1 || status=$?
    printf 'Canary protected exit %s | ' "$status"; cat "$output"
    if ((status != 0)) && grep -Eqi 'stack smashing detected|stack-protector' "$output"; then
        result 'Protected vulnerable fixture detects corruption' PASS
    else
        result 'Protected vulnerable fixture detects corruption' UNVERIFIED
    fi
    result 'Controlled return-address hijack' UNVERIFIED
    echo 'This fixture demonstrates unchecked copying and a compiler canary response. It does not claim control-flow takeover.'
}

run_check() {
    if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
        printf '\n\033[36m=== %s ===\033[0m\n' "$1"
        "$1" 2>&1 | tee "$logs/$1.log" | awk '
            /^\[PASS\]/ { printf "\033[32m%s\033[0m\n", $0; next }
            /^\[FAIL\]/ { printf "\033[31m%s\033[0m\n", $0; next }
            /^\[(SKIPPED|UNVERIFIED)\]/ { printf "\033[33m%s\033[0m\n", $0; next }
            { print }
        ' || exit 1
    else
        printf '\n=== %s ===\n' "$1"
        "$1" 2>&1 | tee "$logs/$1.log" || exit 1
    fi
    echo "Evidence: $logs/$1.log"
}

if [[ $selection == all || $selection == overflow ]]; then run_check overflow; fi
if [[ $selection == all || $selection == attack ]]; then
    if { uname -smr; gcc --version; make build/patched build/vulnerable-off build/vulnerable-protected; } > "$logs/build.log" 2>&1; then
        run_check attack
    else
        cat "$logs/build.log"
        result 'Overflow fixture build' FAIL
    fi
fi
if [[ $selection != overflow && $selection != attack ]]; then
    targets=(binaries)
    tools=(gcc make)
    case $selection in
        bounds) targets=(build/patched build/patched-asan) ;;
        canary) targets=(build/patched build/canary-off); tools+=(objdump) ;;
        nx) targets=(build/nx_probe); tools+=(readelf) ;;
        aslr) targets=(build/aslr-pie build/aslr-nopie); tools+=(readelf) ;;
        all) tools+=(readelf objdump) ;;
    esac
    missing=()
    for tool in "${tools[@]}"; do
        command -v "$tool" >/dev/null || missing+=("$tool")
    done
    if ((${#missing[@]})); then
        echo "Missing tools: ${missing[*]}. Install build-essential and binutils on Ubuntu."
        result 'Linux toolchain' SKIPPED
    elif { uname -smr; gcc --version; make "${targets[@]}"; } > "$logs/build.log" 2>&1; then
        for check in bounds canary nx aslr; do
            if [[ $selection == all || $selection == "$check" ]]; then run_check "$check"; fi
        done
    else
        cat "$logs/build.log"
        result 'Build' FAIL
    fi
fi

awk -F '\t' '
    BEGIN { print "\n=== SECURITY TEST SUMMARY ===" }
    { printf "%-34s %s\n", $1, $2; count[$2]++ }
    END {
        printf "Total %d | Passed %d | Failed %d | Skipped %d | Unverified %d\n",
            NR, count["PASS"], count["FAIL"], count["SKIPPED"], count["UNVERIFIED"]
    }
' "$results" | tee "$logs/$selection-summary.log" || exit 1
awk -F '\t' '$2 == "FAIL" { failed = 1 } END { exit failed }' "$results"
