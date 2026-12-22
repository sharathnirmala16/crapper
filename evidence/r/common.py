"""What crapper reports for the files of one package."""

from pathlib import Path

from crapper.languages.r import functions_in_source


def r_files(root: Path) -> list[Path]:
    return sorted((root / "R").glob("*.[Rr]"))


def functions(root: Path):
    """Each `(file name, crapper Function)` of a package."""

    for path in r_files(root):
        source = path.read_text(encoding="utf-8", errors="replace")
        for function in functions_in_source(source, f"R/{path.name}", str(root)):
            yield path.name, function


def rows(path: str) -> list[list[str]]:
    lines = Path(path).read_text(encoding="utf-8", errors="replace").splitlines()
    return [line.split("\t") for line in lines]
