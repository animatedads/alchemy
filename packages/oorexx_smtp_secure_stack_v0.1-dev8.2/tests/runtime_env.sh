# Source before running ooRexx tests.  The manifest's dependency path alone
# must not hide the actual interpreter's own native libraries.
smtp_rexx_bin="$(command -v "${REXX_BIN:-rexx}")"
smtp_rexx_bin="$(readlink -f "$smtp_rexx_bin")"
smtp_rexx_dir="$(dirname "$smtp_rexx_bin")"
smtp_rexx_prefix="$(dirname "$smtp_rexx_dir")"
export LD_LIBRARY_PATH="$smtp_rexx_prefix/lib:$smtp_rexx_prefix/lib64:$smtp_rexx_dir${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
unset smtp_rexx_bin smtp_rexx_dir smtp_rexx_prefix
