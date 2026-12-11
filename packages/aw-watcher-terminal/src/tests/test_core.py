from unittest.mock import MagicMock

from aw_watcher_terminal.core import (
    TERMINAL_CLASSES,
    SHELL_NAMES,
    should_track,
    pick_leaf,
    build_event_data,
)


def test_should_track_known_terminals():
    for cls in TERMINAL_CLASSES:
        assert should_track(cls) is True


def test_should_track_rejects_browsers_and_unknown():
    assert should_track("firefox") is False
    assert should_track("") is False
    assert should_track(None) is False


def test_pick_leaf_returns_deepest_non_shell():
    # Tree: kitty(1) -> fish(2) -> hx(3) -> rust-analyzer(4)
    root = _proc(1, "kitty", parent=None)
    shell = _proc(2, "fish", parent=root)
    editor = _proc(3, "hx", parent=shell)
    lsp = _proc(4, "rust-analyzer", parent=editor)
    children = [shell, editor, lsp]

    assert pick_leaf(root, lambda _: children).pid == 4


def test_pick_leaf_skips_shells_when_picking_leaf():
    # Tree: kitty(1) -> fish(2)  (only a shell; no leaf to pick)
    root = _proc(1, "kitty", parent=None)
    shell = _proc(2, "fish", parent=root)

    assert pick_leaf(root, lambda _: [shell]) is None


def test_pick_leaf_returns_single_non_shell_child():
    # Tree: kitty(1) -> hx(2)
    root = _proc(1, "kitty", parent=None)
    editor = _proc(2, "hx", parent=root)

    assert pick_leaf(root, lambda _: [editor]).pid == 2


def test_pick_leaf_skips_dead_processes():
    # Simulate a child that vanished: its accessor raises
    def raises(_):
        raise LookupError("gone")

    root = _proc(1, "kitty", parent=None)
    assert pick_leaf(root, raises) is None


def test_pick_leaf_skips_descendants_whose_name_raises():
    # Tree: kitty(1) -> ???(2, name() raises) -> hx(3)
    # The middle process is dead/inaccessible; we should still pick hx.
    root = _proc(1, "kitty", parent=None)

    dying = MagicMock()
    dying.pid = 2
    dying.name.side_effect = LookupError("vanished")

    editor = _proc(3, "hx", parent=None)

    assert pick_leaf(root, lambda _: [dying, editor]).pid == 3


def test_build_event_data_extracts_fields():
    proc = _proc(42, "hx", parent=None,
                 exe="/run/current-system/sw/bin/hx",
                 cmdline=["hx", "/tmp/foo.rs"],
                 cwd="/home/toph/infra")

    event = build_event_data(proc)

    assert event == {
        "pid": 42,
        "name": "hx",
        "exe": "/run/current-system/sw/bin/hx",
        "cmdline": "hx /tmp/foo.rs",
        "cwd": "/home/toph/infra",
    }


def _proc(pid, name, parent, exe=None, cmdline=None, cwd=None):
    """Make a duck-typed process stand-in for unit tests."""
    p = MagicMock()
    p.pid = pid
    p.name.return_value = name
    p.exe.return_value = exe or f"/usr/bin/{name}"
    p.cmdline.return_value = cmdline if cmdline is not None else [name]
    p.cwd.return_value = cwd or "/"
    p.parent = parent
    return p
