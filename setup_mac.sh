#!/bin/bash
# Yap macOS Setup Script
# Sets up everything needed to run Yap on macOS.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "============================================"
echo "  Yap — macOS Setup"
echo "============================================"
echo ""

# --- Step 1: Check macOS ---
if [[ "$(uname)" != "Darwin" ]]; then
    echo "ERROR: This script is for macOS only."
    exit 1
fi

MACOS_VERSION=$(sw_vers -productVersion)
echo "✓ macOS $MACOS_VERSION detected"

# --- Step 2: Check Homebrew ---
if ! command -v brew &> /dev/null; then
    echo ""
    echo "Homebrew is required but not installed."
    echo "Install it from https://brew.sh or run:"
    echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    echo ""
    echo "Then run this script again."
    exit 1
fi
echo "✓ Homebrew found"

# --- Step 3: Install Python 3.12 + tkinter + portaudio ---
# Check for Python 3.11+ (including versioned commands like python3.12)
PYTHON_CMD=""
for cmd in python3 python python3.13 python3.12 python3.11 /opt/homebrew/bin/python3.12 /opt/homebrew/bin/python3.13 /opt/homebrew/bin/python3.11; do
    if command -v "$cmd" &> /dev/null; then
        VERSION=$("$cmd" -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>/dev/null || echo "0.0")
        MAJOR=$(echo "$VERSION" | cut -d. -f1)
        MINOR=$(echo "$VERSION" | cut -d. -f2)
        if [[ "$MAJOR" -ge 3 && "$MINOR" -ge 11 ]]; then
            PYTHON_CMD="$cmd"
            break
        fi
    fi
done

if [[ -z "$PYTHON_CMD" ]]; then
    echo ""
    echo "Python 3.11+ not found. Installing Python 3.12 via Homebrew..."
    brew install python@3.12
    PYTHON_CMD="/opt/homebrew/bin/python3.12"
    if ! command -v "$PYTHON_CMD" &> /dev/null; then
        PYTHON_CMD="python3.12"
    fi
fi
echo "✓ $PYTHON_CMD ($($PYTHON_CMD --version 2>&1))"

# Install tkinter support (required for overlay and control window UI)
PY_MINOR=$("$PYTHON_CMD" -c "import sys; print(sys.version_info.minor)")
PY_MAJOR=$("$PYTHON_CMD" -c "import sys; print(sys.version_info.major)")
TK_FORMULA="python-tk@${PY_MAJOR}.${PY_MINOR}"
if ! "$PYTHON_CMD" -c "import tkinter" &> /dev/null; then
    echo "Installing tkinter ($TK_FORMULA)..."
    brew install "$TK_FORMULA" 2>/dev/null || echo "WARNING: Could not install $TK_FORMULA — tkinter may not work"
fi
echo "✓ tkinter available"

# Install portaudio (required by sounddevice for microphone access)
if ! brew list portaudio &> /dev/null; then
    echo "Installing portaudio (required for microphone access)..."
    brew install portaudio
fi
echo "✓ portaudio installed"

# --- Step 5: Create virtual environment ---
if [[ ! -d ".venv" ]]; then
    echo ""
    echo "Creating virtual environment..."
    "$PYTHON_CMD" -m venv .venv
fi
echo "✓ Virtual environment ready"

# Activate venv
source .venv/bin/activate
echo "✓ Virtual environment activated"

# --- Step 6: Install pip dependencies ---
echo ""
echo "Installing dependencies..."
pip install --upgrade pip -q
pip install -r requirements.txt -q
echo "✓ Dependencies installed"

# --- Step 7: Verify microphone ---
echo ""
echo "Checking microphone..."
python -c "import sounddevice; d = sounddevice.query_devices(kind='input'); print(f'  Mic: {d[\"name\"]}')" 2>/dev/null || {
    echo "WARNING: No microphone detected. Make sure a microphone is connected."
    echo "  Check System Settings > Privacy & Security > Microphone"
}

# --- Step 8: Accessibility permission reminder ---
echo ""
echo "============================================"
echo "  IMPORTANT: Accessibility Permission"
echo "============================================"
echo ""
echo "Yap needs Accessibility permission to:"
echo "  • Detect global hotkeys (Ctrl+Cmd)"
echo "  • Paste transcribed text into apps"
echo ""
echo "If hotkeys don't work after launching Yap:"
echo "  1. Open System Settings"
echo "  2. Go to Privacy & Security > Accessibility"
echo "  3. Add and enable your terminal app (Terminal, iTerm2, etc.)"
echo "     OR add Python: $(which python)"
echo ""

# --- Step 9: Add 'yap' alias for quick launch ---
SHELL_RC="$HOME/.zshrc"
ALIAS_LINE="alias yap='cd \"$SCRIPT_DIR\" && source .venv/bin/activate && python main.py'"
if ! grep -q "alias yap=" "$SHELL_RC" 2>/dev/null; then
    echo "" >> "$SHELL_RC"
    echo "# Yap — speech-to-text" >> "$SHELL_RC"
    echo "$ALIAS_LINE" >> "$SHELL_RC"
    echo "✓ Added 'yap' shortcut — next time just type: yap"
else
    echo "✓ 'yap' shortcut already set up"
fi

# --- Step 10: Run Yap ---
echo "============================================"
echo "  Starting Yap..."
echo "============================================"
echo ""
echo "Hold Ctrl+Cmd to dictate. Release to transcribe."
echo "First run will download the Whisper model (~500MB)."
echo ""
python main.py
