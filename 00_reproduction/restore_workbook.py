"""Reassemble the exact, versioned Mark Data Network workbook."""
from argparse import ArgumentParser
from hashlib import sha256
from os import link
from pathlib import Path
from tempfile import NamedTemporaryFile

DATA = Path(__file__).resolve().parents[1] / "data"
PARTS = DATA / "mark" / "workbook_parts"
MANIFEST = DATA / "input_sha256.txt"


def restore(output: Path) -> None:
    expected, = [
        line.split(maxsplit=1)[0]
        for line in MANIFEST.read_text(encoding="utf-8").splitlines()
        if "Mark workbook (2010.1–2023.2)" in line
    ]
    paths = [PARTS / f"part-{index:02d}" for index in range(1, 5)]
    missing = [p.name for p in paths if not p.is_file()]
    if missing:
        raise ValueError("Missing workbook parts: " + ", ".join(missing))
    if output.exists():
        raise FileExistsError(output)

    digest = sha256()
    with NamedTemporaryFile(dir=output.parent, prefix=".mark-") as staging:
        for path in paths:
            with path.open("rb") as part:
                for block in iter(lambda: part.read(1024 * 1024), b""):
                    staging.write(block)
                    digest.update(block)
        if digest.hexdigest() != expected:
            raise ValueError("The workbook SHA-256 differs from the recorded original.")
        staging.flush()
        link(staging.name, output)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Destination .xlsx path")
    args = parser.parse_args()
    try:
        restore(args.output)
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")
