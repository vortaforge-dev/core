#!/bin/bash

# Color definitions
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Export colors so they are accessible during PS4 expansion under set -u
export RED GREEN YELLOW CYAN NC

print_header() {
    echo -e "${CYAN}====================================================${NC}"
    echo -e "${CYAN}           ADVANCED BASH SCRIPT DEBUGGER            ${NC}"
    echo -e "${CYAN}====================================================${NC}"
}

if [ -z "$1" ]; then
    echo -e "${RED}Usage:${NC} $0 <script_to_debug.sh>"
    exit 1
fi

TARGET_SCRIPT="$1"

if [ ! -f "$TARGET_SCRIPT" ]; then
    echo -e "${RED}Error:${NC} File '$TARGET_SCRIPT' not found!"
    exit 1
fi

print_header

# ==========================================
# 1. STATIC ANALYSIS & SYNTAX CHECK
# ==========================================
echo -e "\n${YELLOW}[*] Running static analysis...${NC}\n"

# Check syntax using bash -n
if ! bash -n "$TARGET_SCRIPT"; then
    echo -e "\n${RED}[✘] Syntax error detected! Please fix syntax errors before debugging.${NC}"
    exit 1
else
    echo -e "${GREEN}[✔] Syntax check passed.${NC}"
fi

# Check shebang
first_line=$(head -n 1 "$TARGET_SCRIPT")
if [[ ! "$first_line" =~ ^#! ]]; then
    echo -e "${YELLOW}[!] Warning: Missing shebang line (e.g., #!/bin/bash).${NC}"
fi

# Check for dangerous rm -rf usage with variables
line_num=0
while IFS= read -r line; do
    ((line_num++))
    if [[ "$line" =~ rm[[:space:]]+.*-[a-zA-Z]*r ]] && [[ "$line" =~ \$ ]]; then
        echo -e "${RED}[CRITICAL WARNING]${NC} Line $line_num: 'rm -rf' contains a variable. If empty, it could wipe system files!"
    fi
done < "$TARGET_SCRIPT"

# ==========================================
# 2. RUNTIME TRACING & EXECUTION
# ==========================================
echo -e "\n${CYAN}====================================================${NC}"
echo -e "${CYAN}             RUNTIME EXECUTION TRACE                ${NC}"
echo -e "${CYAN}====================================================${NC}\n"

read -p "Do you want to run the script in debug mode now? (y/n): " run_confirm
if [[ ! "$run_confirm" =~ ^[Yy]$ ]]; then
    echo "Execution cancelled."
    exit 0
fi

echo -e "${CYAN}----------------------------------------------------${NC}"

# Configure trace prompt for clean output
export PS4='${GREEN}+ [Line ${LINENO}]${NC} '

# Run with tracing (-x), exit on error (-e), and error on unset variables (-u)
bash -eu -x "$TARGET_SCRIPT"
exit_code=$?

echo -e "${CYAN}----------------------------------------------------${NC}"
if [ $exit_code -eq 0 ]; then
    echo -e "${GREEN}[✔] Script completed successfully (Exit code: 0).${NC}"
else
    echo -e "${RED}[✖] Script failed with error (Exit code: $exit_code).${NC}"
fi