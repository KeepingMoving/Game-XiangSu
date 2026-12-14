"""Read the legacy bank in the independent apartment. Stage rebuilds outside Git."""
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
PROJECT = REPO / "room404-zaohua"
BANK = PROJECT / "room404"


def separate(dest):
    if dest is None:
        raise ValueError("Choose a separate --output directory for this legacy renderer")
    resolved = dest.expanduser().resolve()
    if resolved.is_relative_to(REPO) or REPO.is_relative_to(resolved):
        raise ValueError("Legacy tools may only write to a separate staging directory outside the repository")
    return resolved


def stage(dest):
    target = separate(dest)
    if target.is_dir() and any(p.is_symlink() for p in target.iterdir()):
        raise ValueError("Choose a staging folder without symlinks")
    target.mkdir(parents=True, exist_ok=True)
    return target
