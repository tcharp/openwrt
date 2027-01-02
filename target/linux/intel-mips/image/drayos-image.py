#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""
drayos-image.py - wrap a loader and a kernel uImage the way DrayTek's boot
loader ("DrayBoot", a U-Boot derivative) wants its firmware.

What the boot loader of the Vigor166 does with the firmware partition:

    +0x000  u32   length of the image in bytes, a multiple of 4 and at
                  most 0xf00000
    +0x004  ...   a header it does not read when it starts the image
    +0x100  code  it copies 512 KiB from here to 0x80024000 and jumps there
    len-4   u32   the complement of the 32-bit sum of all words before it

It reads the whole image to 0x86000000 first and leaves it there. So the
loader at +0x100 finds the kernel at a fixed offset behind itself; this
script puts the uImage at OFFSET and the kernel's partition parser is told
the same number (openwrt,offset).

The same file is what the boot loader's TFTP server mode accepts under a
name that starts with "v166" and ends in ".bin": there it checks that the
first word equals the file size and that the sum is right.

Usage:
  drayos-image.py LOADER.bin KERNEL.uImage OUTPUT OFFSET [VERSION [MODEL]]

MODEL is the four letters the vendor's header has at 0x18, "v166" (the
default) or "v165".
"""
import struct
import sys

HEADER = 0x100
MAX = 0xf00000


def main():
    if len(sys.argv) not in (5, 6, 7):
        sys.exit(__doc__)
    loader = open(sys.argv[1], "rb").read()
    kernel = open(sys.argv[2], "rb").read()
    offset = int(sys.argv[4], 0)
    version = sys.argv[5] if len(sys.argv) > 5 else "OpenWrt"
    model = sys.argv[6].encode() if len(sys.argv) > 6 else b"v166"
    if len(model) != 4:
        sys.exit("the model has to have four letters")

    if offset % 4 or HEADER + len(loader) > offset:
        sys.exit("loader of %d bytes does not fit in front of 0x%x"
                 % (len(loader), offset))
    if kernel[:4] != b"\x27\x05\x19\x56":
        sys.exit("%s is not a uImage" % sys.argv[2])

    # The vendor's header names the model at 0x18 and the version at 0x20.
    # 0xff in the first byte of word 1 is what the boot loader takes as
    # "any product" where it looks at all.
    head = bytearray(HEADER)
    head[4:8] = b"\xff\xff\xff\xff"
    head[0x18:0x1c] = model
    v = version.encode()[:31]
    head[0x20:0x20 + len(v)] = v

    body = bytearray(head) + loader
    body += b"\0" * (offset - len(body))
    body += kernel
    body += b"\0" * (-len(body) % 4)
    total = len(body) + 4
    if total > MAX:
        sys.exit("image of %d bytes is over the boot loader's limit" % total)
    body[0:4] = struct.pack(">I", total)

    s = sum(struct.unpack(">%dI" % (len(body) // 4), body)) & 0xffffffff
    body += struct.pack(">I", ~s & 0xffffffff)

    open(sys.argv[3], "wb").write(body)


if __name__ == "__main__":
    main()
