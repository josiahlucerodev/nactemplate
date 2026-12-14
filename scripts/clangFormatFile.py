import argparse
import shutil
import sys
from pathlib import Path

sourceRelativePath = Path("externals/nactemplate/.clang-format")
destinationFilename = ".clang-format"


def parseArguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Copy clang-format configuration from template location to the project root."
        )
    )

    parser.add_argument(
        "directory",
        nargs="?",
        default=".",
        help="Project directory to operate on (default: current directory).",
    )

    return parser.parse_args()


def copyClangFormat(projectDirectory: Path) -> None:
    projectDirectory = projectDirectory.expanduser().resolve()

    if not projectDirectory.exists():
        raise FileNotFoundError(
            f"Project directory does not exist: {projectDirectory}"
        )

    if not projectDirectory.is_dir():
        raise NotADirectoryError(
            f"Project path is not a directory: {projectDirectory}"
        )

    sourcePath = projectDirectory / sourceRelativePath
    destinationPath = projectDirectory / destinationFilename

    if not sourcePath.exists():
        raise FileNotFoundError(
            "clang-format source file was not found.\n"
            f"Expected: {sourcePath}"
        )

    if not sourcePath.is_file():
        raise RuntimeError(
            f"clang-format source is not a regular file: {sourcePath}"
        )

    if sourcePath.resolve() == destinationPath.resolve():
        raise RuntimeError(
            "Source and destination refer to the same file:\n"
            f"  {sourcePath}"
        )

    try:
        shutil.copy2(sourcePath, destinationPath)
    except PermissionError as error:
        raise PermissionError(
            "Permission denied while copying clang-format configuration.\n"
            f"Source:      {sourcePath}\n"
            f"Destination: {destinationPath}"
        ) from error
    except OSError as error:
        raise RuntimeError(
            "Failed to copy clang-format configuration.\n"
            f"Source:      {sourcePath}\n"
            f"Destination: {destinationPath}\n"
            f"Reason:      {error}"
        ) from error

    print("clang-format configuration copied successfully.")
    print(f"  Source:      {sourcePath}")
    print(f"  Destination: {destinationPath}")

def main() -> int:
    arguments = parseArguments()

    try:
        copyClangFormat(Path(arguments.directory))
    except (
        FileNotFoundError,
        NotADirectoryError,
        PermissionError,
        RuntimeError,
    ) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    return 0

if __name__ == "__main__":
    sys.exit(main())