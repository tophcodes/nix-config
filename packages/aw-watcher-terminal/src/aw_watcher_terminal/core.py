"""Pure logic for aw-watcher-terminal. No I/O here, so it is testable in isolation."""

from typing import Callable, Iterable, Optional

TERMINAL_CLASSES = frozenset({"kitty", "Alacritty", "alacritty", "foot", "wezterm", "WezTerm"})
SHELL_NAMES = frozenset({"bash", "zsh", "fish", "sh", "dash", "ksh"})


def should_track(window_class: Optional[str]) -> bool:
    """Return True if window_class is a terminal emulator we care about."""
    if not window_class:
        return False
    return window_class in TERMINAL_CLASSES


def pick_leaf(root, children_of: Callable[[object], Iterable[object]]):
    """Pick the last non-shell descendant of `root` in iteration order.

    `children_of(proc)` returns recursive descendants (psutil's
    `Process.children(recursive=True)` semantics, which is depth-first; the
    "last" entry is typically the deepest leaf in a linear pipeline like
    terminal → shell → editor). Pure function: dependency injected so tests
    can stub it.

    Returns the chosen process, or None if `children_of` raises, every
    descendant is a shell, or a descendant whose `.name()` raises is skipped
    leaving nothing usable.
    """
    try:
        descendants = list(children_of(root))
    except Exception:
        return None

    candidates = []
    for proc in descendants:
        try:
            name = proc.name()
        except Exception:
            continue
        if name in SHELL_NAMES:
            continue
        candidates.append(proc)

    return candidates[-1] if candidates else None


def build_event_data(proc) -> dict:
    """Convert a process-like object into a heartbeat data payload.

    Caller is responsible for catching `psutil.Error` if the underlying
    process may have died; this function assumes the process is live.
    """
    return {
        "pid": proc.pid,
        "name": proc.name(),
        "exe": proc.exe(),
        "cmdline": " ".join(proc.cmdline()),
        "cwd": proc.cwd(),
    }
