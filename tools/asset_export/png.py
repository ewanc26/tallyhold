"""Minimal PNG encoder and decoder (RGBA, 8 bits, non-interlaced), standard library only.

The encoder writes no ancillary chunks and uses a fixed zlib level, so the
same pixels always give the same bytes.
"""
import struct
import zlib

SIGNATURE = b"\x89PNG\r\n\x1a\n"


def _chunk(tag, data):
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)


def encode_rgba(width, height, pixels):
    """Return PNG bytes for width x height RGBA pixels (4 bytes per pixel, row-major)."""
    stride = width * 4
    if len(pixels) != stride * height:
        raise ValueError("pixel buffer is %d bytes, expected %d" % (len(pixels), stride * height))
    raw = bytearray()
    for y in range(height):
        raw.append(0)  # filter type None
        raw += pixels[y * stride:(y + 1) * stride]
    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        SIGNATURE
        + _chunk(b"IHDR", header)
        + _chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + _chunk(b"IEND", b"")
    )


def _unfilter(data, width, height, bpp):
    stride = width * bpp
    out = bytearray(stride * height)
    prev = bytearray(stride)
    pos = 0
    for y in range(height):
        kind = data[pos]
        line = bytearray(data[pos + 1:pos + 1 + stride])
        pos += 1 + stride
        for i in range(stride):
            left = line[i - bpp] if i >= bpp else 0
            up = prev[i]
            upleft = prev[i - bpp] if i >= bpp else 0
            if kind == 1:
                line[i] = (line[i] + left) & 0xFF
            elif kind == 2:
                line[i] = (line[i] + up) & 0xFF
            elif kind == 3:
                line[i] = (line[i] + ((left + up) >> 1)) & 0xFF
            elif kind == 4:
                p = left + up - upleft
                pa, pb, pc = abs(p - left), abs(p - up), abs(p - upleft)
                pred = left if pa <= pb and pa <= pc else (up if pb <= pc else upleft)
                line[i] = (line[i] + pred) & 0xFF
            elif kind != 0:
                raise ValueError("unknown PNG filter type %d" % kind)
        out[y * stride:(y + 1) * stride] = line
        prev = line
    return out


def decode_rgba(blob):
    """Return (width, height, RGBA bytes) for an 8-bit RGB or RGBA non-interlaced PNG."""
    if blob[:8] != SIGNATURE:
        raise ValueError("not a PNG file")
    pos = 8
    width = height = colour = interlace = None
    idat = bytearray()
    while pos < len(blob):
        length = struct.unpack(">I", blob[pos:pos + 4])[0]
        tag = blob[pos + 4:pos + 8]
        body = blob[pos + 8:pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            width, height, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", body)
            if depth != 8 or colour not in (2, 6) or interlace != 0:
                raise ValueError("only 8-bit RGB or RGBA, non-interlaced PNG is supported")
        elif tag == b"IDAT":
            idat += body
        elif tag == b"IEND":
            break
    if width is None:
        raise ValueError("PNG has no IHDR chunk")
    bpp = 4 if colour == 6 else 3
    raw = _unfilter(zlib.decompress(bytes(idat)), width, height, bpp)
    if bpp == 4:
        return width, height, bytes(raw)
    rgba = bytearray(width * height * 4)
    rgba[3::4] = b"\xff" * (width * height)
    rgba[0::4] = raw[0::3]
    rgba[1::4] = raw[1::3]
    rgba[2::4] = raw[2::3]
    return width, height, bytes(rgba)
