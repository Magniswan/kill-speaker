import hashlib
import json
import struct
import sys
from pathlib import Path
from zipfile import ZipFile


def main():
    artifact, package_path = map(Path, sys.argv[1:])
    package = json.loads(package_path.read_text(encoding="utf-8"))
    with ZipFile(artifact) as archive:
        assert archive.testzip() is None
        manifest = json.loads(archive.read("manifest.json"))
        assert str(manifest["appid"]) == package["appid"]
        assert manifest["version"] == package["version"]
        assert manifest["appName"] == package["name"]
        assert b"index" in archive.read("app.js.bin")
        for path, entry in manifest["cert"].items():
            data = archive.read(path)
            assert len(data) == entry["size"]
            assert hashlib.md5(data).hexdigest() == entry["md5"]
        assert archive.read("assets/speaker-control.sh").startswith(b"#!/bin/sh\n")
        for path in ("assets/speaker-route", "libs/libjsapi_speaker_control.so"):
            elf = archive.read(path)
            assert elf.startswith(b"\x7fELF\x02\x01")
            assert struct.unpack_from("<H", elf, 18)[0] == 183
        assert b"custom_init_jsapis\x00" in archive.read("libs/libjsapi_speaker_control.so")


if __name__ == "__main__":
    main()
