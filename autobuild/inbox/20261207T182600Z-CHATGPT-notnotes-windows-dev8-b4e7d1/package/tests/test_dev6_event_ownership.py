from pathlib import Path
R=Path(__file__).resolve().parents[1]
def test_event_post_failure_releases_memory():
 s=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'if(!PostMessageW(owner,WIRE_WM_SEMANTIC_EVENT,0,0))p->pending.pop_back()' in s
def test_abandoned_projection_drains_events():
 s=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'std::deque<PendingEvent> pending' in s and 'p->pending.clear()' in s
 assert 'reinterpret_cast<PendingEvent*>' not in s
def test_sphere_documented():
 assert 'Sphere: NotNotes Windows Wire client' in (R/'docs/WINDOWS_SPHERE.md').read_text()
