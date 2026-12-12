from pathlib import Path
import json
R=Path(__file__).resolve().parents[1]
def test_abi():
 s=(R/'include/wire_renderer.h').read_text(); assert '#define WIRE_RENDERER_ABI 6u' in s
 c=json.loads((R/'contracts/wire-windows-target.json').read_text()); assert c['protocol']=='WIRE-UI/0.1' and c['rendererAbi']==6
def test_shared_event_shape():
 s=(R/'rexx/WireApplicationEvent.cls').read_text()
 for x in ['source','trigger','context','timestamp','rendererContext','ui']: assert x in s
def test_renderer_has_no_oorexx_or_business_logic():
 s=(R/'src/wire_windows_renderer.cpp').read_text()
 for x in ['oorexxapi','RexxCreateInterpreter','WireApplicationController','ooDialog']: assert x not in s
def test_native_event_becomes_semantic_event():
 s=(R/'src/wire_windows_renderer.cpp').read_text(); assert 'BN_CLICKED' in s and '"Click"' in s and 'semanticId' in s and 'PostMessageW' in s and 'WIRE_WM_SEMANTIC_EVENT' in s
def test_real_embedded_interpreter_path():
 s=(R/'src/wire_windows_rexx_host.cpp').read_text(); assert 'RexxCreateInterpreter' in s and 'CallProgram' in s
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text(); assert '.WireApplicationEvent~new' in b and '.WireApplicationController~new' in b
def test_private_runtime():
 p=json.loads((R/'packaging/app-package.json').read_text()); assert p['privateRuntime']=='runtime\\oorexx'
def test_oodialog_is_not_dependency():
 alltext='\n'.join(p.read_text(errors='ignore') for p in list((R/'src').glob('*'))+list((R/'rexx').glob('*')))
 assert '::requires \"ooDialog' not in alltext and 'oodialog.dll' not in alltext.lower()
 stage=(R/'scripts/stage-windows-runtime.ps1').read_text(); assert 'oodialog.dll' in stage and 'Remove-Item' in stage
def test_proxy_is_shared_renderer_neutral_contract():
 assert (R/'rexx/WireUIProxy.cls').exists() and (R/'rexx/WireElementProxy.cls').exists()
def test_dev3_materializes_semantic_definition_not_host_widgets():
 h=(R/'src/wire_windows_host.cpp').read_text()
 assert 'windows-qualification.wiredef' in h and 'materialize' in h
 assert '"qualifyButton"' not in h
 d=(R/'definitions/windows-qualification.wiredef').read_text()
 assert 'qualifyButton|BUTTON|appWindow|' in d and 'status|LABEL|appWindow|' in d
def test_dev3_rexx_mutates_through_wire_ui_proxy():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'event~ui~byId("status")~text =' in b
 assert ('WIRE_PATCH|status|text|' in b) or ('WIRE_STATE|status|text|' in b)
 code='\n'.join(x for x in b.splitlines() if not x.lstrip().startswith('/*') and not x.lstrip().startswith('*'))
 assert 'HWND' not in code and 'WM_' not in code
def test_gtk_and_oodialog_are_not_application_dependencies():
 alltext='\n'.join(p.read_text(errors='ignore') for p in list((R/'src').glob('*'))+list((R/'rexx').glob('*')))
 assert '::requires "ooDialog' not in alltext and '::requires "gtk' not in alltext.lower()
def test_dev4_patch_batch_is_semantic_and_multi_property():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 assert b.count('WIRE_PATCH|') + b.count('WIRE_STATE|') >= 2
 assert 'qualifyButton|text|' in b
 assert 'projection.apply(' in h and 'std::getline(lines,line)' in (R/'include/wire_projection.h').read_text()

def test_dev4_has_runnable_application_stager():
 s=(R/'scripts/stage-app.ps1').read_text()
 assert 'stage-windows-runtime.ps1' in s
 assert 'wire-ui.exe' in s and 'definitions' in s and 'rexx' in s


def test_dev5_semantic_model_is_resident_not_rebuilt_per_click():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert '.environment~hasIndex(modelKey)' in b
 assert '.environment[modelKey] = model' in b
 assert 'activationCount' in b
 assert 'semantic activation' in b

def test_dev5_generic_semantic_property_access_stays_renderer_neutral():
 p=(R/'rexx/WireElementProxy.cls').read_text()
 assert '::method getProperty' in p and '::method setProperty' in p
 for forbidden in ['HWND','WM_','GtkWidget','ooDialog']:
  assert forbidden not in p


def test_dev6_revisioned_authoritative_state_projection():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 m=(R/'rexx/WireApplicationModel.cls').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 assert 'WIRE_REVISION|' in b and b.count('WIRE_STATE|') >= 3
 assert 'advanceRevision' in b and '::method advanceRevision' in m
 assert 'projection.apply(' in h and 'rendered_revision' in h
 assert 'next!=revision_+1' in (R/'include/wire_projection.h').read_text()

def test_dev6_snapshot_remains_semantic_not_native():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 envelope='\n'.join(x for x in b.splitlines() if 'WIRE_STATE|' in x or 'WIRE_REVISION|' in x)
 for forbidden in ['HWND','WM_','GtkWidget','ooDialog']:
  assert forbidden not in envelope


def test_dev7_initial_projection_comes_from_authoritative_model_before_run():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 assert 'source == "WIRE.SYSTEM" & trigger == "Snapshot"' in b
 assert 'syncAuthoritativeState' in h
 assert 'dispatch("WIRE.SYSTEM","Snapshot"' in h
 assert h.index('syncAuthoritativeState(app,error)') < h.index('renderer->v->run(app.renderer)')

def test_dev7_snapshot_does_not_dispatch_application_binding():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 snapshot=b[b.index('if source == "WIRE.SYSTEM"'):b.index('/* An action')]
 assert 'controller~dispatch' not in snapshot
 assert 'advanceRevision' not in snapshot
 assert 'WIRE_STATE|' in snapshot and 'WIRE_REVISION|' in snapshot

def test_dev7_materialization_handle_map_is_projection_local():
 h=(R/'src/wire_windows_host.cpp').read_text()
 start=h.index('static bool materialize')
 body=h[start:h.index('static bool syncAuthoritativeState',start)]
 assert 'a.projection.detach()' in body


def test_dev8_f5_replaces_native_projection_without_restarting_rexx():
 r=(R/'src/wire_windows_renderer.cpp').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'VK_F5' in r and 'WIRE_WM_REPROJECT' in r and 'WIRE_REPROJECT' in r
 assert 'for(;;)' in h and 'if(rc==WIRE_REPROJECT)continue;' in h
 assert h.index('app.rexx.start') < h.index('for(;;)')
 assert h.count('app.rexx.start') == 1
 assert 'WIRE.RENDERER' not in b and 'Reproject' not in b


def test_dev8_reprojection_resyncs_from_authoritative_snapshot():
 h=(R/'src/wire_windows_host.cpp').read_text()
 body=h[h.index('static bool buildProjection'):h.index('int WINAPI wWinMain')]
 assert 'wire_windows_renderer_create' in body
 assert 'materialize(app,def,error)' in body
 assert 'syncAuthoritativeState(app,error)' in body
 assert body.index('materialize(app,def,error)') < body.index('syncAuthoritativeState(app,error)')
 assert 'wire::Projection projection' in h


def test_dev8_lifecycle_hint_is_semantic_but_lifecycle_action_is_not():
 d=(R/'definitions/windows-qualification.wiredef').read_text()
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 assert 'lifecycleHint|LABEL|appWindow|' in d
 assert 'WIRE_STATE|lifecycleHint|text|' in b
 assert 'F5' in b


def test_dev9_virtual_list_is_demand_driven_and_bounded():
 r=(R/'src/wire_windows_renderer.cpp').read_text()
 h=(R/'src/wire_windows_host.cpp').read_text()
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 d=(R/'definitions/windows-qualification.wiredef').read_text()
 assert 'messageList|VIRTUAL_LIST|appWindow|' in d
 assert 'RangeRequested' in r and 'LVN_ODCACHEHINT' in r
 assert 'WIRE_MAX_RANGE_REQUEST=100' in r
 assert 'bind_list(WireRenderer*,WireHandle,const WireListSource*){return WIRE_ENOTSUP;}' in r
 assert 'projection.applyRange' in h and 'count>100' in (R/'include/wire_projection.h').read_text()
 assert 'source == "messageList" & trigger == "RangeRequested"' in b
 assert 'count > 100' in b and '200000' in b

def test_dev9_range_rows_use_stable_semantic_identity():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 r=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'mailbox:inbox:uidvalidity:1:uid:' in b
 assert 'WIRE_ROW|messageList|' in b
 assert 'stableId' in r and 'rowSlots' in r

def test_dev9_snapshot_remains_lifecycle_not_range_request():
 b=(R/'rexx/WireWindowsBootstrap.rex').read_text()
 snap=b[b.index('if source == "WIRE.SYSTEM"'):b.index('/* dev9:')]
 assert 'RangeRequested' not in snap
 assert 'controller~dispatch' not in snap

def test_dev11_explicit_estate_host_mode():
 h=(R/'src/wire_windows_host.cpp').read_text()
 r=(R/'src/wire_windows_rexx_host.cpp').read_text()
 assert '--estate-qualification' in h and 'dispatch("WIRE.SYSTEM","Definition"' in h
 assert 'WireWindowsEstateBootstrap.rex' in r and 'WireWindowsBootstrap.rex' in r
 for d in ('wire_ui_server_v0.17','alchemy_objects_v0.8','oorexx_crypto_v0.8.6'):
  assert d in r and d in (R/'scripts/stage-app.ps1').read_text()

def test_dev12_estate_range_is_one_committed_projection():
 h=(R/'src/wire_windows_host.cpp').read_text()
 p=(R/'include/wire_projection.h').read_text()
 native=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'range?&demand:nullptr' in h
 assert 'WIRE_WINDOW|' in p and 'window.rows.size()!=window.count' in p
 assert p.index('set_projection_revision(r,next,0)') < p.index('writeWindow(r,nodes.at(window.id).handle') < p.index('set_projection_revision(r,next,1)')
 assert 'preparedRevision' in native and 'requestViewport' in native

def test_dev14_native_layout_is_ordered_and_semantic_id_independent():
 native=(R/'src/wire_windows_renderer.cpp').read_text()
 assert 'wire::planLayout(items,width,height,p->scroll)' in native
 assert 'p->order.push_back(h)' in native and 'WS_VSCROLL' in native
 assert 'SS_NOPREFIX' in native and 'SS_ENDELLIPSIS' in native
 assert 'n.semanticId=="heading"' not in native and 'n.semanticId=="status"' not in native
 assert 'if(!layout(p))return WIRE_ESTATE;' in native
 assert 'buffer.clear()' in native
