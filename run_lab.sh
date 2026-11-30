#!/usr/bin/env bash
cd -- "$(dirname -- "$0")" || exit 1

while true; do
    cat <<'MENU'

========================================
   BUFFER OVERFLOW SECURITY LAB
   ITIS 3200 - Course Project
========================================
1. Simulate an attempted buffer overflow
2. Test accepted and rejected input
3. Inspect compiler-inserted stack canaries
4. Verify non-executable stack permissions (NX)
5. Check address randomization (ASLR)
6. Run all checks
7. View the latest full summary
8. Compare vulnerable and protected overflow builds
0. Exit
========================================
MENU
    read -r -p 'Enter your choice: ' choice || break
    case $choice in
        1) bash tests/check.sh overflow ;;
        2) bash tests/check.sh bounds ;;
        3) bash tests/check.sh canary ;;
        4) bash tests/check.sh nx ;;
        5) bash tests/check.sh aslr ;;
        6) bash tests/check.sh all ;;
        7)
            if [[ -r evidence/logs/all-summary.log ]]; then
                cat evidence/logs/all-summary.log
            else
                echo 'Choose option 6 to generate a full summary.'
            fi
            ;;
        8) bash tests/check.sh attack ;;
        0) break ;;
        *) echo 'Invalid choice. Enter a number from 0 to 8.' ;;
    esac
done
