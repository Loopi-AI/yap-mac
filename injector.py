import time
import subprocess
import logging

log = logging.getLogger("Yap")


def _pbcopy(text: str):
    """Copy text to macOS clipboard using pbcopy (more reliable than pyperclip)."""
    p = subprocess.Popen(["pbcopy"], stdin=subprocess.PIPE)
    p.communicate(text.encode("utf-8"))


def _pbpaste() -> str:
    """Get clipboard contents using pbpaste."""
    try:
        return subprocess.check_output(["pbpaste"]).decode("utf-8")
    except Exception:
        return ""


def _simulate_paste():
    """Simulate Cmd+V using Quartz CGEvents (more reliable than pyautogui)."""
    from Quartz import (
        CGEventCreateKeyboardEvent, CGEventSetFlags,
        CGEventPost, kCGHIDEventTap, kCGEventFlagMaskCommand,
    )

    # Key code 9 = 'v' on macOS
    V_KEY = 9

    # Key down with Cmd held
    event_down = CGEventCreateKeyboardEvent(None, V_KEY, True)
    CGEventSetFlags(event_down, kCGEventFlagMaskCommand)
    CGEventPost(kCGHIDEventTap, event_down)

    # Key up
    event_up = CGEventCreateKeyboardEvent(None, V_KEY, False)
    CGEventSetFlags(event_up, kCGEventFlagMaskCommand)
    CGEventPost(kCGHIDEventTap, event_up)


def inject_text(text: str):
    """Paste text into the currently focused text field via clipboard."""
    if not text:
        return

    # Save current clipboard
    original = _pbpaste()

    try:
        # Add leading space so consecutive dictations don't run together
        _pbcopy(" " + text)
        time.sleep(0.1)  # Give clipboard time to update

        # Paste using native Quartz events
        _simulate_paste()
        time.sleep(0.25)  # Wait for paste to complete
    except Exception as e:
        log.error(f"Inject error: {e}")
    finally:
        # Restore original clipboard after a delay
        time.sleep(0.1)
        try:
            _pbcopy(original)
        except Exception:
            pass
