# Yap (macOS)

Local speech-to-text dictation tool for macOS. Hold Ctrl+Cmd, speak, release — text appears wherever your cursor is.

## Setup Instructions

When someone opens this project in Claude Code and asks you to "set this up", "install this", or "get this running", follow every step below. Do not skip steps. Verify each step before moving on.

---

### Step 1: Verify macOS

This tool is **macOS-only**. If the user is on Windows or Linux, stop and tell them: "This is the macOS version of Yap. It only supports macOS."

Check the OS:
```
python3 -c "import platform; print(platform.system())"
```
Expected output: `Darwin`. If not, stop here.

---

### Step 2: Check Homebrew

Homebrew is required for installing system dependencies.

```
brew --version
```

**If not installed**, tell the user:
> You need Homebrew installed. Run this in your terminal:
> `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
> Then restart your terminal and run this setup again.

---

### Step 3: Check Python

Yap requires **Python 3.11 or newer**. The default macOS `python3` is usually 3.9 (from Xcode Command Line Tools), which is too old.

Try these commands in order until one returns 3.11+:
```
python3 --version
```
```
python3.12 --version
```
```
/opt/homebrew/bin/python3.12 --version
```

**If none return 3.11+, install Python 3.12:**
```
brew install python@3.12
```
This installs to `/opt/homebrew/bin/python3.12`. The default `python3` may still point to the old system version — use `python3.12` explicitly.

**Remember which python command worked** — use it for all subsequent commands. For example, if `python3.12` worked, use `python3.12` instead of `python3` everywhere below.

---

### Step 4: Install tkinter and portaudio

**Install tkinter** (required for the UI — Homebrew Python does NOT include it by default):
```
brew install python-tk@3.12
```
Match the version to whichever Python you're using (e.g. `python-tk@3.13` for Python 3.13).

Verify it works:
```
<python_command> -c "import tkinter; print('tkinter OK')"
```

**Install portaudio** (required by sounddevice for microphone access):
```
brew install portaudio
```

---

### Step 5: Create virtual environment and install dependencies

```
<python_command> -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

**All packages that must install successfully:**
- faster-whisper (speech-to-text engine)
- sounddevice (audio capture — requires portaudio)
- pynput (hotkey detection — requires Accessibility permission)
- pystray (menu bar icon)
- Pillow (image processing)
- PyYAML (config loading)
- numpy, scipy (audio processing)
- pygame-ce (sound effects)
- pyobjc-framework-Cocoa (macOS overlay window management)
- pyobjc-framework-Quartz (native text injection via CGEvents)

---

### Step 6: Verify microphone

```
<python_command> -c "import sounddevice; print(sounddevice.query_devices(kind='input'))"
```

This should print details about the default input device. If it errors with "No input device", tell the user:
> No microphone detected. Make sure a microphone is connected or your built-in mic is enabled in System Settings > Sound > Input.

---

### Step 7: Verify assets

Check that all required asset files exist:
```
ls assets/
```

Required files:
- `start.wav` — recording start sound effect
- `stop.wav` — recording stop sound effect
- `yap-tray.png` — menu bar icon
- `YAP-logo.png` — app logo

If any are missing, the app will crash on startup. Report which files are missing.

---

### Step 8: Set up Accessibility permission

**This is critical.** Yap needs Accessibility permission to detect global hotkeys and paste text.

Tell the user:
> Before running Yap, you need to grant Accessibility permission:
> 1. Open **System Settings**
> 2. Go to **Privacy & Security > Accessibility**
> 3. Click the **+** button and add your terminal app (Terminal, iTerm2, VS Code, etc.)
> 4. Make sure it's **enabled** (toggled on)
>
> Without this, the Ctrl+Cmd hotkey will not work.

---

### Step 9: Run Yap

```
source .venv/bin/activate
python main.py
```

**What should happen (tell the user):**
1. A small control window appears with an enable/disable toggle and language selector
2. A small dark pill-shaped overlay appears at the bottom-center of the screen, just above the Dock
3. A purple speech bubble icon appears in the **menu bar** (top-right)
4. The menu bar tooltip says "Yap — Loading model..." while the AI model downloads for the first time
5. **FIRST RUN WILL BE SLOW** — the Whisper speech model (~150MB for base) downloads automatically. This can take 1-2 minutes depending on internet speed. Subsequent launches are instant.
6. Once the model loads, the tooltip changes to "Yap — Auto (hold Ctrl+Cmd)"
7. **To test:** Hold Ctrl+Cmd, say something, release. The text should appear wherever their cursor is.

**If the app crashes on startup, check `yap.log` in the project folder** for the error message and troubleshoot from there.

---

### Step 10: Create quick launch shortcut (optional)

Ask the user: "Want me to set up a shortcut so you can launch Yap by just typing `yap` in any terminal?"

If yes, add to `~/.zshrc`:
```bash
alias yap='cd "<FULL_PATH_TO_THIS_FOLDER>" && source .venv/bin/activate && python main.py'
```
Replace `<FULL_PATH_TO_THIS_FOLDER>` with the actual absolute path to the yap-mac folder.

Tell the user:
> Done! Open a new terminal window and type `yap` to launch. This works from anywhere.

---

## Troubleshooting

### Hotkey doesn't work (Ctrl+Cmd)
- **Most common issue:** Accessibility permission not granted
- Go to System Settings > Privacy & Security > Accessibility
- Add and enable your terminal app or Python executable
- You may need to restart your terminal after granting permission

### "No module named X"
A dependency wasn't installed. Run `pip install -r requirements.txt` again (make sure the venv is activated with `source .venv/bin/activate`).

### Text doesn't appear after speaking
- Make sure the cursor is in a text field before releasing the hotkey
- Check that Accessibility permission is granted (needed for paste simulation)
- Check `yap.log` for transcription errors
- CPU transcription may take 1-2 seconds — wait for the stop sound

### Stray "v" pasted instead of text
- Increase the `time.sleep(0.1)` delay in `injector.py` after `_pbcopy()`

### "No microphone detected"
- Check System Settings > Privacy & Security > Microphone
- Make sure your terminal/Python has microphone permission
- Try: `<python_command> -c "import sounddevice; print(sounddevice.query_devices())"`

### Overlay doesn't show
- The overlay uses tkinter which requires Python with Tk support
- Homebrew Python does NOT include tkinter by default — install it with: `brew install python-tk@3.12` (match your Python version)
- Verify with: `<python_command> -c "import tkinter; print('Tk OK')"`

### Model download hangs
- Check internet connection
- The model downloads from Hugging Face — if blocked by a corporate firewall, the user may need to use a different network

---

## How It Works

- **Hold Ctrl+Cmd** → recording starts (start sound plays, overlay expands with waveform)
- **Release** → recording stops (stop sound plays, text is transcribed and pasted)
- **Menu bar icon** → left-click for control window, right-click for language switching
- **Control window** → enable/disable, language selection, quit

## Config

`config.yaml` controls model size, language, hotkey, and device:
```yaml
model: base           # tiny, base, small, medium, large-v3
language: auto        # "auto" or a language code (en, de, da, etc.)
languages:            # enabled languages shown in the control window
  - en
hotkey: ctrl+cmd
device: auto          # auto = CPU on macOS
```

`base` is the default — fast transcription (~1-2s). Use `small` for better accuracy (slower, ~3-4s). `tiny` is fastest but least accurate.

## Files

| File | Purpose |
|---|---|
| `main.py` | Entry point, menu bar, control window, sound effects, config |
| `control_window.py` | Settings panel (toggle, language dropdown/picker, quit) |
| `overlay.py` | Animated waveform pill overlay |
| `recorder.py` | Audio capture + resampling to 16kHz |
| `transcriber.py` | Whisper model loading + transcription |
| `hotkey.py` | Ctrl+Cmd hotkey detection |
| `injector.py` | Clipboard-based text paste |
| `config.yaml` | User config (model, language, device) |
| `setup_mac.sh` | Automated setup script (alternative to manual steps above) |
