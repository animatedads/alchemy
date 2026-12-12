from pathlib import Path
R=Path(__file__).resolve().parents[1]
def test_no_nul_in_cpp():
 assert b"\0" not in (R/'src/wire_windows_renderer.cpp').read_bytes()
def test_no_synthetic_business_rows():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'messageList~setProperty("itemCount", 0)' in b
 assert 'WIRE_RANGE_REJECTED' in b
 assert 'mailbox:inbox:uidvalidity' not in b
def test_revision_checked_before_projection():
 s=(R/'src/wire_windows_host.cpp').read_text()
 s=(R/'include/wire_projection.h').read_text()
 assert s.index('next!=revision_+1') < s.index('for(const auto& c:changes)')
def test_build_passes_oorexx_root():
 assert '-DOOREXX_ROOT=' in (R/'scripts/build-windows.ps1').read_text()
