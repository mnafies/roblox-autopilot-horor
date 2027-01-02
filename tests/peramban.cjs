/* Uji dashboard di browser sungguhan (Edge). Pustakanya tidak ikut plugin:
     npm install playwright-core    di folder mana pun, lalu
     NODE_PATH=<folder itu>/node_modules node tests/peramban.cjs <alamat dashboard> <folder proyek uji> <folder foto> [nama proyek baca saja]
   Proyek uji dibuat dengan tests/proyek_uji.py dan boleh berubah. Proyek baca saja tidak boleh berubah. */
const { chromium } = require("playwright-core");
const fs = require("fs"), path = require("path"), http = require("http");
const [alamat, folder, foto, namaBaca] = process.argv.slice(2);
const HALAMAN = ["ringkasan", "progres", "rancangan", "dokumen", "aset", "hasil", "kualitas", "peluncuran", "setelah-rilis", "riwayat"];
const hasil = [];
const cek = (nama, benar, rinci = "") => { hasil.push(!!benar); console.log(`${benar ? "LULUS" : "GAGAL"}  ${nama}${benar ? "" : `  ${rinci}`}`); };
const tidur = (ms) => new Promise((r) => setTimeout(r, ms));
fs.mkdirSync(foto, { recursive: true });

(async () => {
  const b = await chromium.launch({ channel: "msedge", headless: true, args: ["--autoplay-policy=no-user-gesture-required", "--mute-audio"] });
  const luar = [], galat = [];
  const uji = {}, proyek = [];

  /** Tiap bagian memakai jendela sendiri, jadi semuanya jalan bersamaan. */
  async function jendela() {
    const k = await b.newContext({ viewport: { width: 1360, height: 900 }, colorScheme: "light" });
    const h = await k.newPage();
    h.setDefaultTimeout(45000);
    h.on("request", (r) => { const u = new URL(r.url()); if (/^https?:$/.test(u.protocol) && !["localhost", "127.0.0.1"].includes(u.hostname)) luar.push(r.url()); });
    h.on("pageerror", (e) => galat.push(`${h.url()} ${e.message}`));
    // Yang memang harus ditolak: percobaan prototipe uji dan catatan ke proyek baca saja.
    h.on("console", (m) => { const u = m.location().url; if (m.type() === "error" && !u.startsWith("http://127.0.0.1") && !u.endsWith("/catatan") && !/127\.0\.0\.1/.test(m.text())) galat.push(`${h.url()} ${m.text()} ${u}`); });
    /** Pindah halaman seperti pengguna: lewat alamat, tanpa memuat ulang aplikasinya. */
    const buka = async (id, hal) => {
      const tujuan = `#/${id}/${hal}`;
      if (!h.url().startsWith(alamat)) await h.goto(alamat + tujuan);
      else await h.evaluate((x) => { document.querySelector("#penampil").close(); document.querySelector("#isi").replaceChildren(); location.hash === x ? dispatchEvent(new Event("hashchange")) : (location.hash = x); }, tujuan);
      await h.waitForSelector("#isi h1");
      await tidur(150);
    };
    const lebar = () => h.evaluate(() => document.documentElement.scrollWidth - innerWidth);
    const potret = (n) => h.screenshot({ path: path.join(foto, `${n}.png`) });
    return { k, h, buka, lebar, potret };
  }
  async function semuaHalaman({ h, buka, lebar, potret }, p, awalan) {
    for (const hal of HALAMAN) {
      const awal = Date.now();
      await buka(p.id, hal);
      const judul = await h.locator("#isi h1").first().innerText();
      cek(`${p.judul}: ${hal} terbuka`, judul && !/tidak bisa ditampilkan/i.test(judul) && (await lebar()) <= 0, `${judul}, lebih lebar ${await lebar()}`);
      if (Date.now() - awal > 3000) console.log(`      ${p.judul} ${hal} lambat: ${Date.now() - awal} ms`);
      await potret(`${awalan}-${hal}`);
    }
  }
  proyek.push(...(await (await fetch(`${alamat}api/proyek`)).json()).proyek);
  Object.assign(uji, proyek.find((p) => p.judul === "Kebun Awan"));

  // Video contoh dibuat di sini, karena Python bawaan tidak bisa membuatnya.
  const { k: pembuat } = await jendela();
  const klip = path.join(folder, "docs/studio/bukti/T04/klip.webm");
  if (!fs.existsSync(klip) || fs.statSync(klip).size < 512) {
    const s = await pembuat.newPage();
    const isi = await s.evaluate(async () => {
      const c = Object.assign(document.createElement("canvas"), { width: 640, height: 360 }), g = c.getContext("2d"), a = [];
      const stream = c.captureStream(24);
      const r = new MediaRecorder(stream, { mimeType: "video/webm;codecs=vp8" });
      r.ondataavailable = (e) => a.push(e.data);
      r.start();
      for (let i = 0; i < 60; i++) { g.fillStyle = "#9fd3ee"; g.fillRect(0, 0, 640, 360); g.fillStyle = "#4b9c63"; g.fillRect(0, 260, 640, 100); g.fillStyle = "#f0783c"; g.fillRect(i * 9, 200, 60, 60); stream.getVideoTracks()[0].requestFrame(); await new Promise((x) => setTimeout(x, 33)); }
      await new Promise((x) => { r.onstop = x; r.stop(); });
      return [...new Uint8Array(await new Blob(a).arrayBuffer())];
    });
    if (isi.length < 512) throw Error("Video uji kosong");
    fs.writeFileSync(klip, Buffer.from(isi));
    await s.close();
  }

  const berkasCatatan = path.join(folder, "docs/studio/CATATAN.md"), berkasPasang = path.join(folder, "peluncuran/PASANG.md");

  const bagian = {
    async halaman() {
      const j = await jendela(), { h, buka, lebar, potret } = j;
      await h.goto(alamat);
      await h.waitForSelector(".game");
      cek("halaman Semua game menampilkan semua proyek", (await h.locator(".game").count()) === proyek.length);
      await potret("semua");
      cek("menu samping lengkap di Semua game", (await h.locator("#samping").innerText()).includes("Matikan dashboard"));
      await semuaHalaman(j, uji, "uji");
      await buka(uji.id, "ringkasan");
      // Start the light → dark → light test from the explicit light preference.
      if (await h.getByRole("button", { name: "Mode terang" }).count())
        await h.getByRole("button", { name: "Mode terang" }).click();
      const terang = await h.evaluate(() => getComputedStyle(document.body).backgroundColor);
      await h.getByRole("button", { name: "Mode gelap" }).click();
      cek("mode gelap", (await h.evaluate(() => getComputedStyle(document.body).backgroundColor)) !== terang);
      for (const x of ["ringkasan", "progres", "aset", "kualitas"]) { await buka(uji.id, x); await potret(`gelap-${x}`); }
      await h.getByRole("button", { name: "Mode terang" }).click();
      // Nama tahap pernah bertumpuk di lebar jendela sedang.
      await buka(uji.id, "ringkasan");
      for (const width of [861, 950, 1050, 1090, 1130, 1240, 1360, 1600]) {
        await h.setViewportSize({ width, height: 900 });
        const tumpuk = await h.evaluate(() => {
          const s = [...document.querySelectorAll("#isi .tangga:not(.mini) li > span")].map((e) => { const r = document.createRange(); r.selectNodeContents(e); return r.getBoundingClientRect(); });
          if (s.length < 5) return "nama tahap tidak ketemu";
          return s.flatMap((a, i) => s.slice(i + 1).filter((c) => a.left < c.right - 1 && c.left < a.right - 1 && a.top < c.bottom - 1 && c.top < a.bottom - 1)).length;
        });
        cek(`nama tahap tidak bertumpuk di lebar ${width}`, tumpuk === 0, tumpuk);
      }
      await h.setViewportSize({ width: 390, height: 800 });
      for (const x of HALAMAN) { await buka(uji.id, x); cek(`layar sempit: ${x}`, (await lebar()) <= 0, `lebih ${await lebar()} px`); if (["ringkasan", "aset", "progres"].includes(x)) await potret(`sempit-${x}`); }
      await h.setViewportSize({ width: 1360, height: 900 });
    },
    async bacaSaja() {
      const j = await jendela(), { h, buka } = j;
      for (const p of proyek.filter((x) => namaBaca && x.baca_saja)) await semuaHalaman(j, p, "baca");
      // Proyek baca saja
      for (const p of proyek.filter((x) => namaBaca && x.baca_saja)) {
        await buka(p.id, "ringkasan");
        cek(`${p.judul}: tidak ada tombol catatan`, (await h.getByRole("button", { name: /catatan/i }).count()) === 0);
        const kunci = await h.locator("meta[name=kunci]").getAttribute("content");
        const j = await h.evaluate(async ([id, x]) => (await fetch(`/api/${id}/catatan`, { method: "POST", headers: { "Content-Type": "application/json", "X-Kunci": x }, body: JSON.stringify({ teks: "tidak boleh", tentang: "umum" }) })).status, [p.id, kunci]);
        cek(`${p.judul}: server menolak catatan`, j === 409, j);
      }
    },
    async media() {
      const { h, buka, potret } = await jendela();
      // Media
      await buka(uji.id, "aset");
      const lagu = h.locator("figure", { hasText: "Tema kebun" }).locator("audio");
      await lagu.evaluate((a) => a.play());
      cek("musik diputar", await lagu.evaluate(async (a) => { for (let i = 0; i < 100 && a.currentTime < 0.3; i++) await new Promise((r) => setTimeout(r, 100)); return a.currentTime >= 0.3; }));
      await h.locator("figure", { hasText: "Petik buah" }).locator("audio").evaluate((a) => a.play());
      await tidur(100);
      cek("musik berhenti saat suara lain diputar", await lagu.evaluate((a) => a.paused));
      await h.waitForFunction(() => document.querySelectorAll('.bidang img[src^="blob:"], .bidang img[src^="data:"]').length >= 3, null, { timeout: 15000 }).catch(() => {});
      cek("cuplikan model 3D tergambar", (await h.locator('.bidang img[src^="blob:"], .bidang img[src^="data:"]').count()) >= 3);
      await potret("media-aset");
      await h.getByRole("button", { name: "Buka Kincir" }).click();
      await h.waitForFunction(() => document.querySelector("#penampil")?.innerText.includes("segitiga"), null, { timeout: 15000 }).catch(() => {});
      cek("model 3D terbuka dan geraknya terbaca", (await h.locator("#penampil select").inputValue().catch(() => "")) === "Putar");
      const kanvas = h.locator("#penampil canvas"), satu = await kanvas.screenshot();
      await tidur(500);
      cek("model 3D bergerak", !satu.equals(await kanvas.screenshot({ path: path.join(foto, "media-3d.png") })));
      await h.getByRole("button", { name: "Tutup" }).click();
      await h.getByLabel("Jenis").selectOption("musik");
      cek("saringan aset", (await h.locator("figure").count()) === 1);

      await buka(uji.id, "hasil");
      await h.locator('button.bidang:has(video)').first().click();
      cek("video diputar", await h.waitForFunction(() => document.querySelector("#penampil video")?.currentTime > 0.3).then(() => true, () => false));
      await potret("media-video");
      cek("rancangan dan hasil berdampingan", (await h.locator(".banding").count()) === 2);

      // Prototipe: bisa diklik, tetapi terpisah dari dashboard
      await buka(uji.id, "rancangan");
      await h.locator("#isi button.utama").first().click();
      const bingkai = h.frameLocator("#penampil iframe");
      await bingkai.locator("#petik").click();
      await bingkai.locator("#petik").click();
      cek("prototipe bisa diklik", (await bingkai.locator("#koin").innerText()) === "2");
      await tidur(700);
      const serang = await bingkai.locator("#serang").innerText();
      cek("prototipe tidak bisa memakai dashboard, API, atau internet", serang === "ditolak ditolak ditolak ditolak", serang);
      cek("gambar relatif di prototipe tampil", (await bingkai.locator("img").evaluate((g) => g.naturalWidth)) > 0);
      await potret("prototipe");
    },
    async tulis() {
      const { h, k, buka, potret } = await jendela();
      // Menulis: catatan dan centang
      await buka(uji.id, "aset");
      await h.getByRole("button", { name: "Buka Pohon awan" }).click();
      await h.locator("#penampil").getByRole("button", { name: "Beri catatan" }).click();
      const teks = `Daunnya terlalu gelap ${Date.now()}`;
      await h.getByLabel("Apa yang ingin diubah?").fill(teks);
      await potret("catatan");
      await h.getByRole("button", { name: "Simpan catatan" }).click();
      await h.waitForFunction(() => !document.querySelector("#kotak").open);
      const catatan = fs.readFileSync(berkasCatatan, "utf8");
      cek("catatan masuk ke CATATAN.md beserta berkasnya", catatan.includes(teks) && /Tentang: `art-source\/export\/PohonAwan\.glb`/.test(catatan));
      await buka(uji.id, "ringkasan");
      cek("catatan muncul di Ringkasan", (await h.locator("#isi").innerText()).includes(teks.slice(0, 30)));

      await buka(uji.id, "peluncuran");
      const centang = h.locator('.langkah input[type="checkbox"]').first(), semula = await centang.isChecked(), hitung = () => (fs.readFileSync(berkasPasang, "utf8").match(/^- \[x\]/gim) ?? []).length, n = hitung();
      await centang.click();
      await tidur(600);
      cek("centang tersimpan di PASANG.md", hitung() === n + (semula ? -1 : 1));

      // Berubah sendiri
      await buka(uji.id, "ringkasan");
      await h.evaluate(() => (window.penanda = 1));
      const status = path.join(folder, "docs/studio/STATUS.md"), lama = fs.readFileSync(status, "utf8"), kabar = `langkah uji ${Date.now()}`;
      fs.writeFileSync(status, lama.replace(/- Langkah terakhir: .*/, `- Langkah terakhir: ${kabar}`));
      const muncul = await h.waitForFunction((x) => document.querySelector("#isi").innerText.includes(x), kabar, { timeout: 8000 }).then(() => true, () => false);
      cek("perubahan STATUS.md muncul tanpa memuat ulang", muncul && (await h.evaluate(() => window.penanda)) === 1);
      fs.writeFileSync(status, lama);

      // Cari, tema, layar sempit, papan ketik
      await h.locator("#cari").fill("kincir");
      await h.waitForSelector(".temu li").catch(() => {});
      cek("pencarian menemukan aset", (await h.locator(".temu").innerText().catch(() => "")).includes("Kincir"));
      cek("kotak cari tetap aktif saat mengetik", await h.evaluate(() => document.activeElement?.id === "cari"));
      await potret("cari");

      // Situs lain: halaman jahat di port lain mencoba membaca, menulis, membingkai, dan memuat gambar
      const jahat = http.createServer((q, r) => { r.setHeader("Content-Type", "text/html"); r.end(`<!doctype html><title>lain</title><iframe id=f src="${alamat}"></iframe><img id=g src="${alamat}berkas/${uji.id}/art-source/export/IkonKoin.png">`); });
      await new Promise((r) => jahat.listen(0, "127.0.0.1", r));
      const lain = await k.newPage();
      await lain.goto(`http://127.0.0.1:${jahat.address().port}/`);
      const uji2 = await lain.evaluate(async ([a, id]) => {
        const coba = async (u, o) => { try { const r = await fetch(u, o); return r.type === "opaque" ? "buta" : `TEMBUS ${r.status}`; } catch { return "ditolak"; } };
        return [await coba(`${a}api/proyek`), await coba(`${a}api/${id}/catatan`, { method: "POST", headers: { "Content-Type": "application/json", "X-Kunci": "x" }, body: "{}" }), await coba(`${a}api/${id}/catatan`, { method: "POST", mode: "no-cors", body: '{"teks":"serang"}' }), document.querySelector("#g").naturalWidth];
      }, [alamat, uji.id]);
      cek("situs lain tidak bisa membaca, menulis, atau memuat gambar", uji2[0] === "ditolak" && uji2[1] === "ditolak" && uji2[3] === 0 && !fs.readFileSync(berkasCatatan, "utf8").includes("serang"), JSON.stringify(uji2));
      cek("situs lain tidak bisa membingkai dashboard", !(await lain.frames()[1]?.content().catch(() => ""))?.includes("samping"));
      await lain.close();
      jahat.close();
    },
  };
  const run = ([n, f]) => f().catch((e) => cek(`bagian ${n} selesai`, false, e.message.split("\n").slice(0, 4).join(" ")));
  if (process.env.STUDIO_SERIAL) {
    for (const test of Object.entries(bagian)) {
      await run(test);
      await Promise.all(b.contexts().map(ctx => ctx.close()));
    }
  } else await Promise.all(Object.entries(bagian).map(run));

  cek("tidak ada permintaan ke internet", luar.length === 0, luar.slice(0, 3).join(" "));
  cek("tidak ada galat JavaScript", galat.length === 0, [...new Set(galat)].slice(0, 6).join("\n       "));
  await b.close();
  const gagal = hasil.filter((x) => !x).length;
  console.log(`\n${hasil.length - gagal} dari ${hasil.length} lulus`);
  process.exit(gagal ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(2); });
