from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def test_projection_owns_queue():
 s=(ROOT/'src/wire_windows_renderer.cpp').read_text()
 assert 'std::deque<PendingEvent> pending' in s and 'msg.hwnd==p->main' in s
 assert 'PeekMessageW' not in s and 'reinterpret_cast<PendingEvent*>' not in s
def test_protocol_rejects_multiline_values_before_mutation():
 s=(ROOT/'include/wire_projection.h').read_text()
 assert 'if(!clean(line))return fault(r)' in s
 assert s.index('if(!clean(line))return fault(r)') < s.index('for(const auto& c:changes)')
