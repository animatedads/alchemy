#pragma once
#include <stddef.h>
#include <stdint.h>
namespace umi {
struct ImageView { const uint8_t *data; size_t size; };
// Format: 8 byte magic, u32 little-endian payload length, u32 CRC32, source bytes.
// CRC checks accidental damage only; not an authentication mechanism.
bool open_image(const void *bytes, size_t size, ImageView &out);
uint32_t crc32(const uint8_t *p, size_t n);
}
