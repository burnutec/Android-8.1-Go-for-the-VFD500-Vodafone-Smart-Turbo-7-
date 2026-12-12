#!/usr/bin/env python3
"""
Import the closed-source MediaTek vendor files from the Nokia 1 (FRT) Android 8.1 Go
firmware into the VFD500 build tree.

Run from the LineageOS 15.1 source root:
    python3 device/vodafone/vfd500/tools/import-nokia-firmware.py \
        /mnt/d/Tools/VFD500/Nokia_1_TA-1047_FRT-140A-0-00WW-B02_OST.zip

Accepts: the OST .zip, the .nb0 inside it, or a folder with vendor.img (+ boot.img).
Needs:   debugfs (sudo apt-get install -y e2fsprogs). Nothing else.

Creates vendor/vodafone/vfd500/:
    proprietary/vendor/...   Nokia /vendor (8.1, 00WW_1_40A, Mali r18p0), minus:
                             - Nokia modem/DSP/RF files (the VFD500's own come from device/.../firmware)
                             - files the VFD500 firmware folder replaces (WMT_SOC.cfg, WIFI_RAM_CODE...)
                             - fstab.mt6735 (the device tree provides the VFD500 one)
                             - MTK Gallery plug-in APKs
    vfd500-vendor.mk         PRODUCT_COPY_FILES + PRODUCT_PACKAGES
    Android.mk               prebuilt vendor APKs, symlinks, empty mount-point dirs
    nokia-info.txt           summary for checking
Patches vendor default.prop/build.prop (they load before /system/build.prop, first ro.* wins):
    density 213, single SIM, adb on, no Trusty keystore/gatekeeper (VFD500 has TCL's TEE).
"""
import os, sys, struct, zipfile, shutil, subprocess, tempfile, re

def die(msg):
    print("ERROR:", msg); sys.exit(1)

if len(sys.argv) != 2:
    die(__doc__)
src = os.path.abspath(sys.argv[1])
TOP = os.getcwd()
if not os.path.isfile(os.path.join(TOP, "build/envsetup.sh")):
    die("run this from the LineageOS source root")
DEV = os.path.join(TOP, "device/vodafone/vfd500")
VEN = os.path.join(TOP, "vendor/vodafone/vfd500")
PROP = os.path.join(VEN, "proprietary/vendor")
if not shutil.which("debugfs"):
    die("debugfs missing -> sudo apt-get install -y e2fsprogs")
work = tempfile.mkdtemp(prefix="nokia-import-")

# ------------------------------------------------------------------ get vendor.img (+boot.img)
def nb0_extract(f, want):
    """want: dict {suffix: outpath}; returns {suffix: path}"""
    got = {}
    n = struct.unpack("<I", f.read(4))[0]
    base = 4 + 64 * n
    ents = []
    for _ in range(n):
        e = f.read(64)
        off, size = struct.unpack("<2I", e[:8])
        ents.append((e[16:].split(b"\0")[0].decode(errors="replace"), base + off, size))
    for name, off, size in ents:
        for suf, out in want.items():
            if name.endswith(suf) and suf not in got:
                f.seek(off)
                with open(out, "wb") as o:
                    left = size
                    while left:
                        b = f.read(min(left, 8 << 20)); o.write(b); left -= len(b)
                got[suf] = out
                print(f"  {name}  {size} bytes")
    return got

vendor_img = os.path.join(work, "vendor.img")
boot_img = os.path.join(work, "boot.img")
want = {"-vendor.img": vendor_img, "-boot.img": boot_img}
if os.path.isdir(src):
    shutil.copy(os.path.join(src, "vendor.img"), vendor_img)
    if os.path.exists(os.path.join(src, "boot.img")):
        shutil.copy(os.path.join(src, "boot.img"), boot_img)
elif src.lower().endswith(".zip"):
    z = zipfile.ZipFile(src)
    nb0 = [i for i in z.namelist() if i.lower().endswith(".nb0")]
    if not nb0:
        die("no .nb0 inside the zip")
    print(">> reading", nb0[0])
    with z.open(nb0[0]) as zf:
        # zip members are not seekable in general -> spool the nb0 to disk first
        tmp = os.path.join(work, "fw.nb0")
        with open(tmp, "wb") as o:
            shutil.copyfileobj(zf, o, 16 << 20)
    with open(tmp, "rb") as f:
        nb0_extract(f, want)
    os.remove(tmp)
elif src.lower().endswith(".nb0"):
    print(">> reading", src)
    with open(src, "rb") as f:
        nb0_extract(f, want)
else:
    die("give the OST .zip, the .nb0, or a folder with vendor.img")
if not os.path.exists(vendor_img):
    die("no vendor image found in " + src)

# ------------------------------------------------------------------ sparse -> raw
def unsparse(path):
    with open(path, "rb") as s:
        hdr = s.read(28)
        if struct.unpack("<I", hdr[:4])[0] != 0xED26FF3A:
            return path
        _, _, _, fhs, chs, bs, blocks, chunks, _ = struct.unpack("<I4H4I", hdr)
        out = path + ".raw"
        s.seek(fhs)
        with open(out, "wb") as d:
            for _ in range(chunks):
                ct, _, sz, total = struct.unpack("<2H2I", s.read(chs))
                data = total - chs
                if ct == 0xCAC1:
                    left = data
                    while left:
                        b = s.read(min(left, 8 << 20)); d.write(b); left -= len(b)
                elif ct == 0xCAC2:
                    fill = s.read(4); d.write(fill * (sz * bs // 4))
                elif ct == 0xCAC3:
                    d.seek(sz * bs, 1)
                else:
                    s.read(data)
            d.truncate(blocks * bs)
    os.remove(path)
    return out

print(">> vendor.img -> raw ext4")
vraw = unsparse(vendor_img)

# ------------------------------------------------------------------ dump /vendor
if os.path.exists(VEN):
    shutil.rmtree(VEN)
os.makedirs(PROP)
subprocess.run(["debugfs", "-R", f"rdump / {PROP}", vraw], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
shutil.rmtree(os.path.join(PROP, "lost+found"), ignore_errors=True)
if not os.path.exists(os.path.join(PROP, "build.prop")):
    die("debugfs could not read the vendor image")

# ------------------------------------------------------------------ remove what the VFD500 replaces
fw = os.path.join(PROP, "firmware")
dev_fw = set()
for r, _, fs in os.walk(os.path.join(DEV, "firmware")):
    for x in fs:
        dev_fw.add(os.path.relpath(os.path.join(r, x), os.path.join(DEV, "firmware")))
removed = []
if os.path.isdir(fw):
    for r, _, fs in os.walk(fw):
        for x in fs:
            rel = os.path.relpath(os.path.join(r, x), fw)
            if re.match(r"(modem|dsp|catcher_filter|em_filter)_1_", x) or rel in dev_fw:
                os.remove(os.path.join(r, x)); removed.append(rel)
for x in ("etc/fstab.mt6735",):
    p = os.path.join(PROP, x)
    if os.path.exists(p):
        os.remove(p); removed.append(x)
shutil.rmtree(os.path.join(PROP, "etc/gallery"), ignore_errors=True)
removed.append("etc/gallery/*")

# Connectivity kernel modules come from the device tree (CRC-patched for our kernel)
mdir = os.path.join(PROP, "lib/modules")
if os.path.isdir(mdir):
    for x in os.listdir(mdir):
        if x.endswith(".ko"):
            os.remove(os.path.join(mdir, x)); removed.append("lib/modules/" + x)

# HMD region/client-id table: not needed and malformed (fails the build's xmllint check)
for x in ("etc/HWIDMapTable.xml",):
    p = os.path.join(PROP, x)
    if os.path.exists(p):
        os.remove(p); removed.append(x)

# The build runs xmllint on every copied *.xml: drop any other malformed ones
import xml.dom.minidom
for r, _, fs in os.walk(PROP):
    for x in fs:
        p = os.path.join(r, x)
        if x.endswith(".xml") and not os.path.islink(p):
            try:
                xml.dom.minidom.parse(p)
            except Exception as e:
                os.remove(p); removed.append(os.path.relpath(p, PROP) + "  (malformed xml)")
                print("   dropped malformed", os.path.relpath(p, PROP), "-", e)

# ------------------------------------------------------------------ property patches
def patch_props(path, sets, drops):
    if not os.path.exists(path):
        return
    lines = open(path, encoding="utf-8", errors="replace").read().split("\n")
    out, seen = [], set()
    for l in lines:
        k = l.split("=", 1)[0].strip()
        if k in drops:
            out.append("# VFD500: removed " + l); continue
        if k in sets:
            out.append(f"{k}={sets[k]}"); seen.add(k); continue
        out.append(l)
    for k, v in sets.items():
        if k not in seen:
            out.append(f"{k}={v}")
    open(path, "w").write("\n".join(out))

SETS = {
    "ro.sf.lcd_density": "213",
    "ro.telephony.sim.count": "1",
    "persist.radio.multisim.config": "ss",
    "persist.sys.usb.config": "mtp,adb",
    # VFD500 modem is single-mode lwg (LTE-FDD/WCDMA/GSM), not a world-mode image
    "ro.mtk_md_world_mode_support": "0",
}
DROPS = {"ro.hardware.gatekeeper", "ro.hardware.keystore", "ro.hardware.kmsetkey",
         # Nokia fingerprint != ours -> "vendor image mismatch" warning at boot
         "ro.vendor.build.fingerprint", "ro.vendor.build.thumbprint"}
for f in ("default.prop", "build.prop"):
    patch_props(os.path.join(PROP, f), SETS if f == "default.prop" else {k: v for k, v in SETS.items() if k != "persist.sys.usb.config"}, DROPS)

# ------------------------------------------------------------------ makefiles
files, links, emptydirs, apks = [], [], [], []
for r, ds, fs in os.walk(PROP):
    for x in fs + ds:
        p = os.path.join(r, x); rel = os.path.relpath(p, PROP)
        if os.path.islink(p):
            links.append((rel, os.readlink(p)))
        elif os.path.isfile(p):
            if rel.endswith(".apk"):
                apks.append(rel)
            elif not rel.endswith(".jar"):
                files.append(rel)
        elif os.path.isdir(p) and not os.listdir(p):
            emptydirs.append(rel)
files.sort(); links.sort(); emptydirs.sort(); apks.sort()

mods = []
with open(os.path.join(VEN, "Android.mk"), "w") as m:
    m.write("# Generated by import-nokia-firmware.py\nLOCAL_PATH := $(call my-dir)\nifeq ($(TARGET_DEVICE),vfd500)\n\n")
    for a in apks:
        name = os.path.splitext(os.path.basename(a))[0]
        mods.append(name)
        m.write("include $(CLEAR_VARS)\n")
        m.write(f"LOCAL_MODULE := {name}\nLOCAL_MODULE_TAGS := optional\nLOCAL_MODULE_CLASS := APPS\n")
        m.write(f"LOCAL_SRC_FILES := proprietary/vendor/{a}\nLOCAL_CERTIFICATE := PRESIGNED\n")
        m.write("LOCAL_MODULE_SUFFIX := .apk\nLOCAL_DEX_PREOPT := false\nLOCAL_VENDOR_MODULE := true\n")
        m.write("include $(BUILD_PREBUILT)\n\n")
    m.write("include $(CLEAR_VARS)\nLOCAL_MODULE := vfd500-vendor-fixups\nLOCAL_MODULE_CLASS := FAKE\n")
    m.write("LOCAL_MODULE_TAGS := optional\ninclude $(BUILD_SYSTEM)/base_rules.mk\n$(LOCAL_BUILT_MODULE):\n")
    m.write("\t@mkdir -p $(dir $@)\n")
    for d in emptydirs:
        m.write(f"\t@mkdir -p $(TARGET_OUT_VENDOR)/{d}\n")
    for rel, tgt in links:
        m.write(f"\t@mkdir -p $(dir $(TARGET_OUT_VENDOR)/{rel}) && ln -sfn {tgt} $(TARGET_OUT_VENDOR)/{rel}\n")
    m.write("\t@touch $@\n\nendif\n")
mods.append("vfd500-vendor-fixups")

with open(os.path.join(VEN, "vfd500-vendor.mk"), "w") as m:
    m.write("# Generated by import-nokia-firmware.py - Nokia 1 (FRT) 8.1 vendor, VFD500 modem/fstab excluded\n")
    m.write("PRODUCT_COPY_FILES += \\\n")
    for f in files:
        m.write(f"    vendor/vodafone/vfd500/proprietary/vendor/{f}:$(TARGET_COPY_OUT_VENDOR)/{f} \\\n")
    m.write("\nPRODUCT_PACKAGES += \\\n" + "".join(f"    {x} \\\n" for x in mods) + "\n")
open(os.path.join(VEN, "BoardConfigVendor.mk"), "w").write("# generated\n")

# ------------------------------------------------------------------ info
def grep(path, pat):
    try:
        return [l for l in open(path, errors="replace").read().split("\n") if re.search(pat, l)]
    except OSError:
        return []
mali = subprocess.run(["sh", "-c", f"strings {PROP}/lib/egl/libGLES_mali.so | grep -oE 'r[0-9]+p[0-9]+-[0-9a-z]+' | sort | uniq -c | sort -rn | head -1"],
                      capture_output=True, text=True).stdout.strip()
with open(os.path.join(VEN, "nokia-info.txt"), "w") as o:
    o.write("source: " + src + "\n")
    o.write("\n".join(grep(f"{PROP}/build.prop", r"ro\.vendor\.build\.(fingerprint|date=)|ro\.board\.platform")) + "\n")
    o.write("mali: " + mali + "\n")
    o.write(f"files {len(files)}  symlinks {len(links)}  emptydirs {emptydirs}  apks {apks}\n")
    o.write("removed: " + ", ".join(removed) + "\n")
    o.write("patched default.prop:\n" + "\n".join(grep(f"{PROP}/default.prop", r"lcd_density|sim\.count|multisim|usb\.config|VFD500")) + "\n")
    o.write("lib/hw: " + " ".join(sorted(os.listdir(f"{PROP}/lib/hw"))) + "\n")
    o.write("bin/hw: " + " ".join(sorted(os.listdir(f"{PROP}/bin/hw"))) + "\n")
    o.write("etc/init/hw: " + " ".join(sorted(os.listdir(f"{PROP}/etc/init/hw"))) + "\n")
    o.write("firmware left: " + " ".join(sorted(os.listdir(fw))) + "\n")
shutil.rmtree(work, ignore_errors=True)
print(f">> done: {len(files)} files, {len(links)} symlinks, {len(apks)} apks, empty dirs {emptydirs}")
print(f">> mali {mali}")
print(">> summary:", os.path.join(VEN, "nokia-info.txt"), " (copy it to /mnt/d/Tools/VFD500/)")
