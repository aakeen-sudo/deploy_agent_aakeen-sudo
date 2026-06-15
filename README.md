# deploy_agent_aakeen-sudo

Automated Project Bootstrapping & Process Management — ALU Foundation Programme

This repository contains a shell script that acts as a **Project Factory**: it automatically scaffolds the full workspace for the Student Attendance Tracker application, configures it via the command line, and handles system signals gracefully.

---

## Files in this Repo

| File | Description |
|---|---|
| `setup_project.sh` | Master shell script — directory creation, file generation, `sed` manipulation, and `trap` |
| `README.md` | This file |

---

## How to Run

### 1. Clone the repo
```bash
git clone https://github.com/aakeen-sudo/deploy_agent_aakeen-sudo.git
cd deploy_agent_aakeen-sudo
```

### 2. Make the script executable
```bash
chmod +x setup_project.sh
```

### 3. Run the script

**Option A — prompted for identifier:**
```bash
./setup_project.sh
```
The script will ask: `Enter project identifier (e.g. cohort_01):`

**Option B — pass identifier directly:**
```bash
./setup_project.sh cohort_01
```

This creates a folder named `attendance_tracker_cohort_01/` in your current directory.

---

## What the Script Does (Step by Step)

```
[1/4] Creates the directory structure
      attendance_tracker_V1/
      ├── attendance_checker.py
      ├── Helpers/
      │   ├── assets.csv
      │   └── config.json
      └── reports/
          └── reports.log

[2/4] Writes all four source files into their correct locations

[3/4] Prompts you to optionally update attendance thresholds
      Uses sed to edit config.json in-place if you choose yes

[4/4] Health check — verifies python3 is installed and all
      required files exist, printing ✔ or ✘ for each
```

---

## Threshold Configuration

During step 3, the script asks:
```
Update thresholds? [y/N]:
```

If you enter `y`, you will be prompted for:
- **Warning threshold** (default: 75%) — students below this get a WARNING alert
- **Failure threshold** (default: 50%) — students below this get an URGENT/FAIL alert

The failure threshold must be lower than the warning threshold. The script validates your input and rejects invalid values.

These values are written directly into `Helpers/config.json` using `sed`.

---

## How to Run the Attendance Checker

After the bootstrap completes:
```bash
cd attendance_tracker_{input}
python3 attendance_checker.py
```

Output is logged to `reports/reports.log`. Each subsequent run archives the previous log automatically.

---

## Triggering the Archive Feature (SIGINT / Ctrl+C)

The script has a `trap` that catches `SIGINT` (Ctrl+C). To trigger it:

1. Start the script normally
2. Press **Ctrl+C** at any point after the folder has been created

The script will:
1. **Bundle** whatever has been created so far into `attendance_tracker_{input}_archive.tar.gz` in your current directory
2. **Delete** the incomplete `attendance_tracker_{input}/` folder
3. Exit cleanly

**Example:**
```bash
./setup_project.sh cohort_01
# Press Ctrl+C during execution...

# [SIGNAL] Interrupt detected. Initiating cleanup...
# [ARCHIVE] Bundling incomplete project → attendance_tracker_cohort_01_archive.tar.gz
# [ARCHIVE] Saved: attendance_tracker_cohort_01_archive.tar.gz
# [CLEANUP] Removing incomplete directory: attendance_tracker_cohort_01
# [EXIT] Bootstrap cancelled. Workspace cleaned.
```

You can inspect or restore the archive with:
```bash
tar -xzf attendance_tracker_cohort_01_archive.tar.gz
```

---

## Requirements

- Bash 4+
- `python3` (for running `attendance_checker.py` after setup)
- Standard Unix tools: `sed`, `tar`, `mkdir`, `rm`

> Tested on Ubuntu 24.04 / macOS with GNU sed.  
> On macOS, `sed -i` requires a backup suffix — use `sed -i '' ...` or install GNU sed via Homebrew.
