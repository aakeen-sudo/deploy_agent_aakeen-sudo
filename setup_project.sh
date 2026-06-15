#!/usr/bin/env bash

# =============================================================================
# Project Factory: Student Attendance Tracker Bootstrap Script
# =============================================================================

# ── Colour palette ────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Banner ────────────────────────────────────────────────────────────────────
echo -e "${CYAN}${BOLD}"
echo "╔══════════════════════════════════════════════════════╗"
echo "║       Attendance Tracker — Project Factory           ║"
echo "╚══════════════════════════════════════════════════════╝"
echo -e "${RESET}"

# ── Step 1: Get project name suffix from user ─────────────────────────────────
if [[ -n "$1" ]]; then
    INPUT="$1"
else
    read -rp "$(echo -e "${BOLD}Enter project identifier (e.g. cohort_01): ${RESET}")" INPUT
fi

if [[ -z "$INPUT" ]]; then
    echo -e "${RED}[ERROR] No identifier provided. Exiting.${RESET}"
    exit 1
fi

PROJECT_DIR="attendance_tracker_${INPUT}"
ARCHIVE_NAME="attendance_tracker_${INPUT}_archive"

# ── SIGINT Trap ───────────────────────────────────────────────────────────────
cleanup() {
    echo -e "\n${YELLOW}[SIGNAL] Interrupt detected. Initiating cleanup...${RESET}"

    if [[ -d "$PROJECT_DIR" ]]; then
        echo -e "${YELLOW}[ARCHIVE] Bundling incomplete project → ${ARCHIVE_NAME}.tar.gz${RESET}"
        tar -czf "${ARCHIVE_NAME}.tar.gz" "$PROJECT_DIR" 2>/dev/null && \
            echo -e "${GREEN}[ARCHIVE] Saved: ${ARCHIVE_NAME}.tar.gz${RESET}"

        echo -e "${YELLOW}[CLEANUP] Removing incomplete directory: ${PROJECT_DIR}${RESET}"
        rm -rf "$PROJECT_DIR"
    fi

    echo -e "${RED}[EXIT] Bootstrap cancelled. Workspace cleaned.${RESET}"
    exit 1
}

trap cleanup SIGINT

# ── Step 2: Create directory architecture ────────────────────────────────────
echo -e "\n${BOLD}[1/4] Creating directory structure...${RESET}"

# Check if project directory already exists
if [[ -d "$PROJECT_DIR" ]]; then
    echo -e "  ${YELLOW}${RESET}  Directory '${PROJECT_DIR}' already exists."
    echo -ne "  Overwrite and continue? [y/N]: "
    read -r OVERWRITE
    if [[ ! "$OVERWRITE" =~ ^[Yy]$ ]]; then
        echo -e "${RED}[EXIT] Aborted to prevent overwrite. Choose a different identifier.${RESET}"
        exit 1
    fi
    echo -e "  ${YELLOW}ℹ${RESET}  Continuing into existing directory..."
fi

# Attempt directory creation and catch permission errors
if ! mkdir -p "${PROJECT_DIR}/Helpers" 2>/dev/null; then
    echo -e "  ${RED}  [ERROR] Permission denied: cannot create '${PROJECT_DIR}/Helpers'.${RESET}"
    echo -e "       Try running with sufficient permissions or choose a different location."
    exit 1
fi

if ! mkdir -p "${PROJECT_DIR}/reports" 2>/dev/null; then
    echo -e "  ${RED}  [ERROR] Permission denied: cannot create '${PROJECT_DIR}/reports'.${RESET}"
    exit 1
fi

echo -e "  ${GREEN}${RESET}  ${PROJECT_DIR}/"
echo -e "  ${GREEN}${RESET}  ${PROJECT_DIR}/Helpers/"
echo -e "  ${GREEN}${RESET}  ${PROJECT_DIR}/reports/"

# ── Step 3: Populate source files ────────────────────────────────────────────
echo -e "\n${BOLD}[2/4] Populating source files...${RESET}"

# ── attendance_checker.py ──
cat > "${PROJECT_DIR}/attendance_checker.py" << 'PYEOF'
import csv
import json
import os
from datetime import datetime

def run_attendance_check():
    # 1. Load Config
    with open('Helpers/config.json', 'r') as f:
        config = json.load(f)
    
    # 2. Archive old reports.log if it exists
    if os.path.exists('reports/reports.log'):
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        os.rename('reports/reports.log', f'reports/reports_{timestamp}.log.archive')

    # 3. Process Data
    with open('Helpers/assets.csv', mode='r') as f, open('reports/reports.log', 'w') as log:
        reader = csv.DictReader(f)
        total_sessions = config['total_sessions']
        
        log.write(f"--- Attendance Report Run: {datetime.now()} ---\n")
        
        for row in reader:
            name = row['Names']
            email = row['Email']
            attended = int(row['Attendance Count'])
            
            # Simple Math: (Attended / Total) * 100
            attendance_pct = (attended / total_sessions) * 100
            
            message = ""
            if attendance_pct < config['thresholds']['failure']:
                message = f"URGENT: {name}, your attendance is {attendance_pct:.1f}%. You will fail this class."
            elif attendance_pct < config['thresholds']['warning']:
                message = f"WARNING: {name}, your attendance is {attendance_pct:.1f}%. Please be careful."
            
            if message:
                if config['run_mode'] == "live":
                    log.write(f"[{datetime.now()}] ALERT SENT TO {email}: {message}\n")
                    print(f"Logged alert for {name}")
                else:
                    print(f"[DRY RUN] Email to {email}: {message}")

if __name__ == "__main__":
    run_attendance_check()
PYEOF

# ── assets.csv ──
cat > "${PROJECT_DIR}/Helpers/assets.csv" << 'CSVEOF'
Email,Names,Attendance Count,Absence Count
alice@example.com,Alice Johnson,14,1
bob@example.com,Bob Smith,7,8
charlie@example.com,Charlie Davis,4,11
diana@example.com,Diana Prince,15,0
CSVEOF

# ── config.json ──
cat > "${PROJECT_DIR}/Helpers/config.json" << 'JSONEOF'
{
    "thresholds": {
        "warning": 75,
        "failure": 50
    },
    "run_mode": "live",
    "total_sessions": 15
}
JSONEOF

# ── reports.log ──
cat > "${PROJECT_DIR}/reports/reports.log" << 'LOGEOF'
--- Attendance Report Run: 2026-02-06 18:10:01.468726 ---
[2026-02-06 18:10:01.469363] ALERT SENT TO bob@example.com: URGENT: Bob Smith, your attendance is 46.7%. You will fail this class.
[2026-02-06 18:10:01.469424] ALERT SENT TO charlie@example.com: URGENT: Charlie Davis, your attendance is 26.7%. You will fail this class.
LOGEOF

echo -e "  ${GREEN}${RESET}  attendance_checker.py"
echo -e "  ${GREEN}${RESET}  Helpers/assets.csv"
echo -e "  ${GREEN}${RESET}  Helpers/config.json"
echo -e "  ${GREEN}${RESET}  reports/reports.log"

# ── Step 4: Dynamic configuration via sed ────────────────────────────────────
echo -e "\n${BOLD}[3/4] Attendance Threshold Configuration${RESET}"
echo -e "  Current defaults  →  Warning: ${YELLOW}75%${RESET}  |  Failure: ${YELLOW}50%${RESET}"
echo -ne "  Update thresholds? [y/N]: "
read -r UPDATE_CHOICE

if [[ "$UPDATE_CHOICE" =~ ^[Yy]$ ]]; then

    # Warning threshold — must be numeric
    while true; do
        echo -ne "  New Warning threshold (1-100) [default 75]: "
        read -r NEW_WARNING
        NEW_WARNING="${NEW_WARNING:-75}"
        if [[ "$NEW_WARNING" =~ ^[0-9]+$ ]] && (( NEW_WARNING >= 1 && NEW_WARNING <= 100 )); then
            break
        fi
        echo -e "  ${RED}[ERROR] Invalid input. Enter a whole number between 1 and 100.${RESET}"
    done

    # Failure threshold — must be numeric and less than warning
    while true; do
        echo -ne "  New Failure threshold (1-100) [default 50]: "
        read -r NEW_FAILURE
        NEW_FAILURE="${NEW_FAILURE:-50}"
        if [[ "$NEW_FAILURE" =~ ^[0-9]+$ ]] && (( NEW_FAILURE >= 1 && NEW_FAILURE <= 100 )); then
            if (( NEW_FAILURE < NEW_WARNING )); then
                break
            fi
            echo -e "  ${RED}[ERROR] Failure threshold must be less than Warning threshold (${NEW_WARNING}).${RESET}"
        else
            echo -e "  ${RED}[ERROR] Invalid input. Enter a whole number between 1 and 100.${RESET}"
        fi
    done

    CONFIG_FILE="${PROJECT_DIR}/Helpers/config.json"

    sed -i \
        -e "s/\"warning\": [0-9]*/\"warning\": ${NEW_WARNING}/" \
        -e "s/\"failure\": [0-9]*/\"failure\": ${NEW_FAILURE}/" \
        "$CONFIG_FILE"

    echo -e "  ${GREEN}${RESET}  config.json updated  →  Warning: ${CYAN}${NEW_WARNING}%${RESET}  |  Failure: ${CYAN}${NEW_FAILURE}%${RESET}"
else
    echo -e "  ${CYAN}ℹ${RESET}  Keeping defaults (Warning: 75%  |  Failure: 50%)"
fi

# ── Step 5: Environment / health check ───────────────────────────────────────
echo -e "\n${BOLD}[4/4] Environment Health Check${RESET}"

# Python check
if PYTHON_VER=$(python3 --version 2>&1); then
    echo -e "  ${GREEN}${RESET}  Python3 found        →  ${PYTHON_VER}"
else
    echo -e "  ${YELLOW}${RESET}  Python3 not found. Install it to run attendance_checker.py."
fi

# Directory structure validation
REQUIRED_PATHS=(
    "${PROJECT_DIR}/attendance_checker.py"
    "${PROJECT_DIR}/Helpers/assets.csv"
    "${PROJECT_DIR}/Helpers/config.json"
    "${PROJECT_DIR}/reports/reports.log"
)

ALL_OK=true
for PATH_ITEM in "${REQUIRED_PATHS[@]}"; do
    if [[ -e "$PATH_ITEM" ]]; then
        echo -e "  ${GREEN}${RESET}  ${PATH_ITEM}"
    else
        echo -e "  ${RED}${RESET}  MISSING: ${PATH_ITEM}"
        ALL_OK=false
    fi
done

# ── Final summary ─────────────────────────────────────────────────────────────
echo ""
if $ALL_OK; then
    echo -e "${GREEN}${BOLD}╔══════════════════════════════════════════════════════╗"
    echo -e "║   Bootstrap complete! Project ready.                 ║"
    echo -e "╚══════════════════════════════════════════════════════╝${RESET}"
    echo -e "  ${BOLD}Location:${RESET}  $(pwd)/${PROJECT_DIR}"
    echo -e "  ${BOLD}Run app :${RESET}  cd ${PROJECT_DIR} && python3 attendance_checker.py"
else
    echo -e "${RED}${BOLD}[WARNING] Bootstrap completed with missing files. Check errors above.${RESET}"
fi

echo ""