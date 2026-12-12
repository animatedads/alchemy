from pathlib import Path
R=Path(__file__).resolve().parents[1]
def test_intention_composer():
 d=(R/'definitions/windows-qualification.wiredef').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'intentionInput|TEXT_INPUT' in d
 assert 'actionInput' in h and 'inputText(*input,value)' in (R/'src/wire_windows_renderer.cpp').read_text()
 assert '.InitechHelpDeskSession~new' in b
 assert 'session~handle(detailValue)' in b
 assert 'NOTNOTES_DATA_ROOT' in b
 assert 'WIRE_INTENTION_ERROR' in b
 assert 'WIRE_REVISION|' in b
