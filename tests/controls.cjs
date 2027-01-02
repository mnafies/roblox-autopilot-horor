/* Owner controls and phone monitor. The Python child owns an isolated temporary
   home, ephemeral ports and a synthetic project. Never accepts a real project. */
const { chromium, firefox } = require("playwright-core");
const { spawn } = require("node:child_process");
const readline = require("node:readline");
const path = require("node:path");
const assert = require("node:assert/strict");
const fixture = String.raw`
import json, os, sys, tempfile, threading
from pathlib import Path
with tempfile.TemporaryDirectory() as home:
    os.environ.update(HOME=home, USERPROFILE=home)
    import dashboard as d
    assert d.RUMAH.parent.resolve() == Path(home).resolve()
    game = Path(home) / "fixture"
    docs = game / "docs/studio"
    docs.mkdir(parents=True)
    (docs/"STATUS.md").write_text("# Status\n- Game: Fiction\n- Tahap: B\n\n## Menunggu owner\n\n- Lihat pilihan\n")
    (docs/"BACKLOG.md").write_text("## Menunggu\n\n- [ ] T01: Task Bab 1\n  - Tahap: 1 Prototipe\n")
    p = d.Proyek(d.daftarkan(game))
    with d.Server(0) as server:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        print(json.dumps([server.port,p.id,d.pusat.grant(p)]),flush=True)
        threading.Thread(target=d.pantau,args=(p,),daemon=True).start()
        sys.stdin.readline()
        server.shutdown()
`;
(async () => {
  const browser =
    process.env.TEST_CHANNEL === "firefox"
      ? await firefox.launch()
      : await chromium.launch({ channel: process.env.TEST_CHANNEL || "msedge" });
  const child = spawn("python", ["-X", "utf8", "-c", fixture], {
    cwd: path.resolve(__dirname, "../dashboard"),
    stdio: ["pipe", "pipe", "inherit"],
    windowsHide: true,
  });
  try {
    const lines = readline.createInterface({ input: child.stdout })[Symbol.asyncIterator]();
    const [port, id, key] = JSON.parse((await lines.next()).value);
    const url = (await lines.next()).value.split(" ")[0];
    const token = (await lines.next()).value;
    assert.match(url, /^http:\/\/localhost:\d+\/$/);
    const page = await browser.newPage({ viewport: { width: 360, height: 844 } });
    const button = (name) => page.getByRole("button", { name, exact: true }).first();
    const open = (name) => page.goto("http://localhost:" + port + "/#/" + id + "/" + name);
    await open("agen");
    async function submit(name, invalid = false) {
      await button(name).click();
      const pass = page.locator("dialog #kode");
      await pass.fill(invalid ? "invalid" : key);
      const response = page.waitForResponse((r) => r.url().endsWith("/kendali"));
      await button("Konfirmasi").click();
      assert.equal((await response).status(), invalid ? 409 : 200);
      if (invalid) {
        await page.locator("dialog [role=alert]").waitFor();
        await button("Batal").click();
      } else {
        await page.locator("dialog[open]").waitFor({ state: "detached" });
        await page.getByText("Keputusan tersimpan", { exact: true }).first().waitFor();
        await page.waitForSelector("#isi:not([aria-busy]) h1");
      }
    }
    await submit("Jeda tugas baru", true);
    await submit("Jeda tugas baru");
    await submit("Lanjutkan penugasan");
    await button("Jeda tugas baru").waitFor();
    await submit("Atur prioritas");
    await page.getByText("T01", { exact: true }).first().waitFor();
    await open("persetujuan");
    await submit("Minta revisi");
    await button("Setujui arah kreatif").waitFor({ state: "hidden" });
    console.log("PASS owner authorization, pause/resume, priority, creative revision");
    await page.goto(url);
    await page.fill("#kode", token);
    await button("Hubungkan").click();
    await page.getByText("1 menunggu owner").waitFor();
    assert(!(await page.locator("body").innerText()).includes("Fiction"));
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    await button("Putuskan").click();
    assert(!(await page.locator("section").isVisible()));
    console.log("PASS mobile monitor connect, redaction, disconnect");
  } finally {
    child.stdin.end();
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
