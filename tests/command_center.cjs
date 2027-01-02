/* Browser QA on a local fixture. Pass the localhost URL, project id and output directory.
   Uses playwright-core with Edge. Optionally set AXE_PATH to a local axe.min.js file. */
const { chromium, firefox } = require("playwright-core");
const fs = require("node:fs"),
  path = require("node:path");
const [url, id, dir] = process.argv.slice(2);
if (!/^http:\/\/localhost:\d+\/$/.test(url) || !/^[a-z0-9-]+$/.test(id)) throw Error("Local fixture only");
fs.mkdirSync(dir, { recursive: true });
const times = [],
  errors = [],
  issues = [];
const pages =
  "ringkasan agen progres persetujuan notifikasi rancangan bab aset suara sinema hasil kualitas pemain sistem biaya dokumen riwayat peluncuran setelah-rilis".split(
    " ",
  );
(async () => {
  const browser =
    process.env.TEST_CHANNEL === "firefox"
      ? await firefox.launch()
      : await chromium.launch({
          channel: process.env.TEST_CHANNEL || "msedge",
          headless: true,
          args: ["--mute-audio", "--autoplay-policy=no-user-gesture-required"],
        });
  try {
    const page = await browser.newPage({ colorScheme: "dark", reducedMotion: "reduce" });
    page.setDefaultTimeout(45000);
    page.on("pageerror", (e) => errors.push(String(e)));
    page.on("request", (r) => {
      if (/^https?:/.test(r.url()) && !/^http:\/\/(localhost|127\.0\.0\.1):/.test(r.url()))
        errors.push("external request");
    });
    const open = async (name) => {
      const start = Date.now();
      await page.goto(url + "#/" + id + "/" + name);
      await page.waitForFunction(
        (n) =>
          document.querySelector("nav [aria-current=page]")?.hash.endsWith("/" + n) &&
          document.querySelector("#isi:not([aria-busy]) h1"),
        name,
      );
      await page.evaluate(() => document.fonts.ready);
      times.push(Date.now() - start);
      if ((await page.locator("main h1").first().innerText()).includes("Tidak bisa")) errors.push(name);
    };
    await open("ringkasan");
    if (process.env.AXE_PATH) await page.evaluate(fs.readFileSync(process.env.AXE_PATH, "utf8"));
    for (const name of pages) {
      await open(name);
      for (const width of [1440, 1920, 768, 390, 360]) {
        await page.setViewportSize({ width, height: width > 900 ? 1000 : width === 768 ? 1024 : 844 });
        await page.waitForTimeout(65);
        const faults = await page.evaluate(() => {
          const bad = [];
          if (document.documentElement.scrollWidth > innerWidth) bad.push("overflow");
          for (const e of document.querySelectorAll("button,a,input,select,textarea,audio,video")) {
            if (!e.getClientRects().length) continue;
            if (
              !e.textContent.trim() &&
              !e.labels?.length &&
              !e.title &&
              !e.getAttribute("aria-label") &&
              !e.querySelector("img[alt]") &&
              !e.controls &&
              e.tagName !== "VIDEO"
            )
              bad.push(e.outerHTML.slice(0, 80));
          }
          return bad;
        });
        if (faults.length) errors.push([name, width, ...faults.slice(0, 3)]);
        if ([1440, 360].includes(width) || name === "ringkasan" || name === "suara") {
          await page.screenshot({ path: path.join(dir, name + "-" + width + ".png") });
          if (["ringkasan", "suara", "biaya", "bab"].includes(name) && [360, 1440].includes(width))
            await page.screenshot({
              path: path.join(dir, name + "-" + width + ".jpg"),
              type: "jpeg",
              quality: 93,
            });
        }
        if (width === 1440 && process.env.AXE_PATH) {
          const result = await page.evaluate(async () => {
            if (!window.axe) return ["axe missing"];
            const data = await axe.run({
              runOnly: { type: "tag", values: ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa"] },
            });
            return data.violations.map((v) => [v.id, v.nodes.slice(0, 3).map((n) => n.target)]);
          });
          if (result.length) issues.push([name, ...result]);
        }
      }
      console.log(name, times.at(-1), errors.length, issues.length);
    }
    await page.locator("#menu").click();
    await page.locator("nav a").first().focus();
    await page.keyboard.press("Escape");
    if (await page.locator("#samping").isVisible()) errors.push("drawer");
    await page.setViewportSize({ width: 1440, height: 940 });
    await page.locator(".logo button").click();
    if (!(await page.locator("body.collapsed").count())) errors.push("collapse");
    await page.locator(".logo button").click();
    await open("biaya");
    await page.locator(".filter select").first().selectOption("day");
    await page.locator(".filter select").first().selectOption("month");
    await page.locator(".filter select").last().selectOption("codex");
    if (await page.locator(".bar").count()) await page.locator(".bar").first().click();
    await open("agen");
    await page.locator(".filter select").first().selectOption("dikerjakan");
    await page.locator(".filter select").last().selectOption("id");
    await open("rancangan");
    await page.getByRole("button", { name: "Sembunyikan spoiler" }).click();
    await page.getByRole("button", { name: "Tampilkan detail cerita" }).click();
    await open("notifikasi");
    await page.locator(".filter select").selectOption("new");
    await open("suara");
    if (await page.locator(".player audio").count()) {
      await page.locator(".player select").first().selectOption("0.75");
      await page
        .locator(".player audio")
        .first()
        .evaluate((a) => a.play());
      await page.getByText("Lihat gelombang").first().click();
      await page.locator(".player canvas").first().waitFor({ state: "visible" });
      await page.getByText("Audisi tersamar").click();
      if (await page.locator(".take details").count()) errors.push("metadata blind");
      await page.getByText("Akhiri audisi").click();
      await page.getByLabel("Cari dialog").fill("xxx");
      await page.getByText("Tidak ada dialog").waitFor();
    }
  } finally {
    await browser.close();
    const sorted = times.slice().sort((a, b) => a - b);
    const report = { times, errors, issues, median: sorted[Math.floor(sorted.length / 2)] };
    fs.writeFileSync(path.join(dir, "report.json"), JSON.stringify(report, null, 2));
    console.log(JSON.stringify(report).slice(0, 950));
    if (errors.length || issues.length) process.exitCode = 1;
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
