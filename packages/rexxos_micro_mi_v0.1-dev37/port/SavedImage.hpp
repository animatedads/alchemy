#pragma once
#include <stddef.h>
#include <stdint.h>
namespace umi {
// r13938 LP64 little-endian saved image: size word includes itself.
// Source is a trusted immutable commissioning image, not a job LOAD payload.
struct SavedImageView { const uint8_t *body; size_t body_size; size_t file_size; };
bool inspect_saved_image(const void *bytes,size_t length,SavedImageView &out);
bool bind_saved_image(const void *bytes,size_t length);
bool get_saved_image(SavedImageView &out);
bool copy_saved_image(const SavedImageView &view,void *target,size_t capacity);
unsigned saved_image_selftest(unsigned count);
}
