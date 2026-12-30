#pragma once
// Native errno namespace uses the pinned x86-64 ABI's numeric codes.
// Null means the error is outside the supported catalogue.
const char *umi_error_text(int) noexcept;
// Invoke only after job activities are quiesced, before recycling storage.
void umi_reset_ctext() noexcept;
