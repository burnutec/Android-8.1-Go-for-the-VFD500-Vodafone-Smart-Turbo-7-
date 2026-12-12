#!/usr/bin/env python3
"""VFD 500 source patches for LineageOS 15.1. Run from the top of the source tree:
       python3 device/vodafone/vfd500/patches/apply-patches.py
Each patch is applied once (safe to re-run)."""
import os, re, sys

def patch(path, marker, old_re, new, desc):
    if not os.path.exists(path):
        sys.exit(f"!! {path} not found - run this from ~/lineage")
    s = open(path).read()
    if marker in s:
        print(f"== already applied: {desc}"); return
    s2, n = re.subn(old_re, new, s, count=1, flags=re.S)
    if n != 1:
        sys.exit(f"!! could not find the code to patch for: {desc} ({path})")
    open(path, "w").write(s2); print(f"++ applied: {desc}")

# 1) MediaTek consys BT (MT6735) answers HCI_READ_LOCAL_EXTENDED_FEATURES with an
#    error / short reply. Stock Oreo CHECK()s and aborts com.android.bluetooth.
#    Treat it as "no extended feature pages" instead.
patch("system/bt/hci/src/hci_packet_parser.cc",
      "VFD500: MTK controller",
      r"(static void parse_read_local_extended_features_response\(.*?uint8_t\* stream = read_command_complete_header\(.*?\);\s*)CHECK\(stream != NULL\);",
      r"""\1if (stream == NULL) {
    // VFD500: MTK controller doesn't support this command; report page 0 only.
    *page_number_ptr = 0;
    *max_page_number_ptr = 0;
    buffer_allocator->free(response);
    return;
  }""",
      "BT: tolerate missing READ_LOCAL_EXTENDED_FEATURES reply (MediaTek)")

# 2) Knock-on of 1): "LE host supported" lives in extended features page 1, which the
#    MTK controller doesn't return, so ble_supported ended up false and BLE init
#    CHECK-failed (controller.cc "Check failed: ble_supported"). The stack already
#    enables LE host support when page 0 says the controller supports LE - trust that.
patch("system/bt/device/src/controller.cc",
      "VFD500: page 0 LE",
      r"ble_supported\s*=\s*last_features_classic_page_index\s*>=\s*1\s*&&\s*HCI_LE_HOST_SUPPORTED\(features_classic\[1\]\.as_array\);",
      r"""ble_supported = (last_features_classic_page_index >= 1 &&
                   HCI_LE_HOST_SUPPORTED(features_classic[1].as_array)) ||
                  // VFD500: page 0 LE support is enough (MTK has no page 1)
                  HCI_LE_SPT_SUPPORTED(features_classic[0].as_array);""",
      "BT: BLE support from feature page 0 (MediaTek)")
