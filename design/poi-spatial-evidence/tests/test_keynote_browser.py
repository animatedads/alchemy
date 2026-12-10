"""Actual Chromium DOM/layout qualification; in-memory fetch fixture, NOT HTTP/Wire/LDAP."""
import argparse,json,os
from pathlib import Path
from playwright.sync_api import sync_playwright,expect
root=Path(__file__).resolve().parents[1]/'web/noc'
fixture=json.loads((root/'world-noc.json').read_text())
parser=argparse.ArgumentParser()
parser.add_argument('--screenshots',type=Path)
args=parser.parse_args()
if args.screenshots:args.screenshots.mkdir(parents=True,exist_ok=True)
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH','/usr/bin/chromium'),args=['--no-sandbox'])
 print('Chromium',b.version)
 page=b.new_page(viewport={'width':1440,'height':900});errors=[]
 page.set_default_timeout(3000)
 page.on('pageerror',lambda e:errors.append(str(e)))
 html=(root/'world-noc.html').read_text();tag='<script type="module" src="./world-noc.js"></script>'
 assert html.count(tag)==1
 page.set_content(html.replace(tag,''))
 page.evaluate('fixture=>{window.fixture=fixture;window.fetch=async()=>({ok:true,json:async()=>structuredClone(window.fixture)})}',fixture)
 page.add_script_tag(content=(root/'world-noc.js').read_text(),type='module')
 rows=page.locator('#centres tr'); cards=page.locator('#cards'); markers=page.locator('#map circle.marker'); status=page.locator('#sourceStatus')
 expect(rows).to_have_count(4);expect(page.locator('#notice')).to_contain_text('QUALIFICATION FIXTURE');expect(markers).to_have_count(4)
 print('PASS exact fixture labels, rows and markers')
 rows.nth(0).click();expect(cards).to_contain_text('SELECTED QUEUE DEPTH7');expect(page.locator('#historyStatus')).to_contain_text('sample order, not elapsed time');expect(page.locator('#series circle title')).to_have_count(2)
 print('PASS selected native gauge and explicit sample-order graph')
 markers.first.focus();page.keyboard.press('Enter');expect(markers.first).to_be_focused();page.keyboard.press('Tab');expect(markers.nth(1)).to_be_focused();page.keyboard.press('Space');expect(markers.nth(1)).to_be_focused();expect(cards).to_contain_text('SELECTED QUEUE DEPTHUNAVAILABLE')
 print('PASS keyboard focus and mixed-time metric suppression')
 rows.nth(2).click();expect(page.locator('#details')).to_contain_text('INCOMPLETE');rows.nth(3).click();expect(page.locator('#details')).to_contain_text('UNOBSERVED')
 page.locator('#provider').select_option('Google');expect(rows).to_have_count(2);page.locator('#provider').select_option('Azure');expect(rows).to_have_count(1);expect(page.locator('#details')).to_contain_text('Select a centre');page.locator('#provider').select_option('ALL');expect(rows).to_have_count(4)
 print('PASS missing observations and filter selection invalidation')
 page.locator('#connections').uncheck();expect(page.locator('#map line[stroke-dasharray]')).to_have_count(0);page.locator('#connections').check();expect(page.locator('#map line[stroke-dasharray]')).to_have_count(1)
 print('PASS link toggle')
 rows.first.click()
 if args.screenshots:page.screenshot(path=str(args.screenshots/'desktop.png'),full_page=True)
 page.set_viewport_size({'width':390,'height':844});assert page.evaluate('document.documentElement.scrollWidth<=innerWidth')
 if args.screenshots:page.screenshot(path=str(args.screenshots/'mobile.png'),full_page=True)
 print('PASS 390px viewport without horizontal document overflow')
 def cleared():
  expect(rows).to_have_count(0);expect(markers).to_have_count(0);expect(cards).to_be_empty();expect(page.locator('#stamp')).to_be_empty();expect(page.locator('#provider')).to_be_disabled()
 page.evaluate('window.fetch=async()=>({ok:false})');page.locator('#restoreFixture').click();expect(status).to_contain_text('DATA UNAVAILABLE');cleared()
 print('PASS failed reload clears all prior readings')
 page.evaluate('window.fetch=async()=>({ok:true,json:async()=>({...window.fixture,evidence:"OBSERVED_INSTRUMENTATION"})})');page.locator('#restoreFixture').click();expect(status).to_contain_text('Expected native qualification fixture');cleared()
 print('PASS non-fixture projection rejected without retaining old data')
 page.evaluate('window.fetch=async()=>({ok:true,json:async()=>{throw Error("malformed fixture")}})');page.locator('#restoreFixture').click();expect(status).to_contain_text('malformed fixture');cleared()
 print('PASS malformed JSON fails closed')
 page.evaluate('()=>{window.pending=[];window.fetch=()=>new Promise(resolve=>window.pending.push(resolve))}')
 page.locator('#restoreFixture').click();expect(status).to_contain_text('Loading');cleared();page.locator('#restoreFixture').click()
 page.evaluate('window.pending[1]({ok:true,json:async()=>structuredClone(window.fixture)})');expect(rows).to_have_count(4);expect(page.locator('#provider')).to_be_enabled()
 page.evaluate('window.pending[0]({ok:false})');page.wait_for_timeout(100);expect(rows).to_have_count(4);expect(status).to_contain_text('Native qualification fixture')
 print('PASS overlapping reloads: old failure cannot erase newer success')
 page.locator('#restoreFixture').click();page.locator('#restoreFixture').click();page.evaluate('window.pending[3]({ok:false})');expect(status).to_contain_text('DATA UNAVAILABLE');cleared();page.evaluate('window.pending[2]({ok:true,json:async()=>structuredClone(window.fixture)})');page.wait_for_timeout(100);cleared()
 print('PASS overlapping reloads: old success cannot restore rejected projection')
 assert not errors,errors
 print('PASS zero uncaught browser exceptions')
 b.close()
print('PASS browser fixture qualification; no live HTTP, Wire, LDAP or grid qualification')
