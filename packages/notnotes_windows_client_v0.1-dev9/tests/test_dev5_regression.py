from pathlib import Path
R=Path(__file__).resolve().parents[1]
def test_rexx_newline_sanitization():
 s=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'changestr(x2c("0D"), replyText' in s
 assert 'changestr(x2c("0A"), replyText' in s
def test_f5_does_not_poison_reprojection():
 s=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'bool reprojecting{}, committed{}' in s
 assert 'if(!p||!p->reprojecting)PostQuitMessage(0)' in s
 assert 'msg.message==WM_KEYDOWN&&msg.wParam==VK_F5' in s
