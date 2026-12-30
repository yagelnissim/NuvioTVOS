"""Select the newest validated patch baseline not newer than the candidate."""
import re
import sys

def select(version):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ValueError(f"Invalid upstream version: {version}")
    return ("nuvio-patches-3.6.1" if tuple(map(int, version.split("."))) >= (3, 6, 1)
            else "nuvio-patches")

if __name__ == "__main__":
    print(select(sys.argv[1]))
