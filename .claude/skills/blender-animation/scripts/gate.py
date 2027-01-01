"""No preview GIF of an animation that fails its style check. Plain Python.
check_style.py stamps each .blend it checks; whatever makes a GIF calls require() first. A stamp only holds for the
file as it was checked."""
import hashlib, os


def digest(blend):
    with open(blend, "rb") as f: return hashlib.sha1(f.read()).hexdigest()


def stamp(blend, failures):
    with open(blend + ".style", "w", encoding="utf-8") as f:
        f.write("\n".join(["passed " + digest(blend) if not failures else "failed", *failures]) + "\n")


def why_not(blend):
    """None if a GIF may be made of this file, else the reason."""
    path = blend + ".style"
    if not os.path.isfile(blend): return f"{blend} is missing"
    if not os.path.isfile(path): return f"{blend} has not been checked: run check_style.py on it"
    with open(path, encoding="utf-8") as f: lines = f.read().splitlines()
    if lines[0].startswith("failed"): return "\n".join([f"{blend} fails its style check:", *lines[1:]])
    if lines[0] != "passed " + digest(blend): return f"{blend} changed after its style check: run check_style.py again"
    return None


def mark(folder, blend):
    """Note in a folder of rendered frames which file, as it was then, they show."""
    with open(os.path.join(folder, "source.txt"), "w", encoding="utf-8") as f: f.write(f"{blend}\n{digest(blend)}\n")


def require_frames(*folders):
    for folder in folders:
        path = os.path.join(folder, "source.txt")
        if not os.path.isfile(path): raise SystemExit(f"NO PREVIEW GIF. {folder} does not say which .blend it shows")
        with open(path, encoding="utf-8") as f: blend, shown = f.read().splitlines()
        require(blend)
        if shown != digest(blend): raise SystemExit(f"NO PREVIEW GIF. {folder} shows an older {blend}: render again")


def require(*blends):
    reasons = [r for r in map(why_not, blends) if r]
    if reasons: raise SystemExit("NO PREVIEW GIF. Fix the animation first.\n" + "\n".join(reasons))
