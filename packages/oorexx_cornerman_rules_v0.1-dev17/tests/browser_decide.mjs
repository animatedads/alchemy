/* browser_decide.mjs -- PA03 in Chromium: the HTML snippet as it is given, on a shop's page, against the
 * real desk. node tests/browser_decide.mjs PATH-OF-PLAYWRIGHT. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
import { spawn } from "node:child_process"; import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)(process.argv[2]); let bad = 0; const say = (n, ok, x = "") => { console.log(ok ? "PASS" : "FAIL", n, ok ? "" : x); if (!ok) bad++; };
const server = spawn("python3", ["-I", "tests/client_server.py", "browser"]); const url = await new Promise(r => server.stdout.once("data", d => r(String(d).trim())));
const b = await chromium.launch({ executablePath: process.env.CHROME || undefined }), p = await b.newPage(); const calls = []; p.on("request", r => { if (r.method() === "POST") calls.push(r); });
const seen = () => p.locator("[data-decide]").isVisible(), base = url.replace("/page", ""), wait = () => p.waitForTimeout(700);
await p.goto(url); await wait(); say("hidden before anything is known", !(await seen()));
await p.fill("#age", "44"); await p.selectOption("#place", "UK"); await wait(); say("shown when permitted is yes", await seen());
await p.fill("#age", "15"); const at = await seen(); await wait(); say("hidden at once when an input changes, and stays hidden for no", !at && !(await seen()));
await p.fill("#age", "44"); await p.selectOption("#place", "FR"); await wait(); say("hidden when no rule decides", !(await seen()));
await p.selectOption("#place", "UK"); await wait(); const again = await seen(); await fetch(base + "/down"); await p.fill("#age", "45"); await wait(); say("hidden when the rules cannot be reached", again && !(await seen()));
await fetch(base + "/up"); await p.fill("#age", "46"); await wait(); const r = calls.at(-1), a = JSON.parse(await (await r.response()).text());
say("a page gets status and the listed result, nothing else", JSON.stringify(a) === '{"result":{"permitted":"yes"},"status":"DECIDED"}', JSON.stringify(a)); say("no parameter in an address, and no cookie", !r.url().includes("?") && !(await r.allHeaders()).cookie);
await p.route("**/api/public/**", async (x) => { const age = JSON.parse(x.request().postData()).parameters.age; await new Promise(s => setTimeout(s, age === 60 ? 1500 : 50)); await x.continue(); });
await p.fill("#age", "60"); await p.waitForTimeout(400); await p.fill("#age", "12"); await p.waitForTimeout(2200); say("a late answer does not overtake a newer question", !(await seen()));
const q = await b.newPage(); await q.goto(url.replace("127.0.0.1", "localhost")); await q.fill("#age", "44"); await q.selectOption("#place", "UK"); await q.waitForTimeout(700); say("a site that is not listed gets nothing", !(await q.locator("[data-decide]").isVisible()));
await b.close(); server.stdin.end("\n"); console.log("browser_decide:", bad, "FAIL"); process.exit(bad ? 1 : 0);
