"""Prefix a Bridge test with addresses from the 64tass VICE label file.

Usage: prepare.py <labels> <test.js> <out.js>
ZP contains zero-page labels, LABELS contains every address, and MAIN is
the entry of the frame loop, where the preceding game step has finished.
"""

import json
import re
import sys
from pathlib import Path

LABEL_LINE = re.compile(r"^al ([0-9a-f]+) \.(\w+)$", re.MULTILINE)


def read_addresses(labels_path):
    """Read the emitted VICE label names and hexadecimal addresses."""
    return {name: int(address, 16) for address, name in LABEL_LINE.findall(labels_path.read_text())}


def prepare_test(labels_path, test_path, output_path):
    """Write the JavaScript address declarations followed by the original script."""
    addresses = read_addresses(labels_path)
    zero_page = {name: address for name, address in addresses.items() if address < 256}
    declarations = (
        f"const ZP={json.dumps(zero_page)};\n"
        f"const LABELS={json.dumps(addresses)};\n"
        f"const MAIN={addresses['main']};\n"
    )
    output_path.write_text(declarations + test_path.read_text())


if __name__ == "__main__":
    prepare_test(*(Path(argument) for argument in sys.argv[1:4]))
