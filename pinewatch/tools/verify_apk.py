"""Inspect the signed universal trial/release APK with the Android SDK tools."""
import hashlib
import re
import struct
import subprocess
import sys
import zipfile
from pathlib import Path


def require(condition, message):
    if not condition:
        raise SystemExit("APK check failed: " + message)


def run(*args):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE, text=True).stdout


def verify_elf(zf, entry):
    with zf.open(entry) as lib:
        hdr = lib.read(64)
        require(hdr[:6] == b"\x7fELF\x02\x01", entry+" isn't ELF64")
        table = struct.unpack_from("<Q", hdr, 32)[0]
        stride, count = struct.unpack_from("<HH", hdr, 54)
        lib.seek(table)
        alignments = []
        for i in range(count):
            seg = struct.unpack("<IIQQQQQQ", lib.read(stride))
            if seg[0] == 1:
                alignments.append(seg[7])
                require((seg[2]-seg[3]) % 16384 == 0, entry+" incongruent LOAD address")
        require(alignments and min(alignments)>=16384, entry+" not 16KiB-compatible")
        print(entry, "minimum LOAD alignment", min(alignments))


def verify(path):
    result = run("apksigner", "verify", "--verbose", "--print-certs", path)
    for ver in (2, 3):
        require(re.search(rf'^Verified using v{ver} scheme .*: true$', result, re.M), "v%d signing" % ver)
    run("zipalign", "-c", "-P", "16", "4", path)
    manifest = run("aapt", "dump", "badging", path)
    xml = run("aapt", "dump", "xmltree", path, "AndroidManifest.xml")
    for token in ["name='com.supermanyqq.pinewatch.crossroads'", "versionCode='10'",
                  "versionName='0.10.0'", "application-label:'松果哨兵'", "sdkVersion:'24'",
                  "targetSdkVersion:'36'"]:
        require(token in manifest, token)
    for token in ["android.intent.action.MAIN","android.intent.category.LAUNCHER","com.godot.game.GodotAppLauncher"]:
        require(token in xml, token)
    require("android:debuggable(0x0101000f)=(type 0x12)0xffffffff" not in xml, "debuggable")
    perms = re.findall(r"^uses-permission[^:]*: name='([^']+)'", manifest, re.M)
    require(perms==["android.permission.VIBRATE"], "unexpected permissions "+str(perms))
    with zipfile.ZipFile(path) as apk:
        require(apk.testzip() is None, "zip integrity")
        names = apk.namelist()
        require(len(names) == len(set(names)), "duplicate archive entries")
        libs = [p for p in names if p.startswith("lib/") and p.endswith(".so")]
        require({p.split('/')[1] for p in libs} == {"arm64-v8a", "x86_64"}, "architectures")
        for entry in libs:
            verify_elf(apk, entry)
        for entry in names:
            require(not entry.startswith(("assets/tests/","assets/tools/","assets/build/","assets/docs/")), entry)
            require(not entry.lower().endswith((".py",".jks",".keystore",".p12",".apk",".save",".env")), entry)
        folder = "assets/art/baked/"
        for i in range(16):
            require(folder + f"island{i}.scn" in names, f"island {i} not baked")
        for label, expected in [("actor", 54), ("tower", 24)]:
            models = [n for n in names if n.startswith(folder + label) and n.endswith(".res")]
            require(len(models) == expected, "baked " + label + " models")
        for licence in ["Godot","GodotThirdParty","Fredoka","WoodlandSC"]:
            require(len(apk.read("assets/legal/"+licence+".txt"))>1000, licence)
        for key in ["assets/project.binary","assets/main.gdc","assets/core/battle.gdc","assets/ui/actions.gdc",
                    "assets/view/board.gdc","assets/art/kit.png.import","assets/audio/siege.ogg.import"]:
            require(key in names, "missing " + key)
    print("Signed v2/v3, 16KiB alignment, manifest, assets and licenses OK")
    print(hashlib.sha256(Path(path).read_bytes()).hexdigest(), path)


if __name__ == '__main__':
    verify(sys.argv[1])
