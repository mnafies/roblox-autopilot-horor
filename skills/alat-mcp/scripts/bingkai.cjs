/* Melihat dan mengukur rekaman video_capture tanpa ffmpeg: bingkainya jadi satu lembar foto, suaranya jadi angka.
     npm install playwright-core    di folder mana pun, lalu
     NODE_PATH=<folder itu>/node_modules node bingkai.cjs <rekaman.mp4> <lembar.jpg> [dari detik] [sampai detik] [jarak detik]
   Tanpa "dari detik", lembarnya mulai 0,1 detik sebelum suara pertama. Butuh Microsoft Edge. */
const { chromium } = require("playwright-core");
const fs = require("fs"), path = require("path"), { pathToFileURL } = require("url");
const [video, hasil, dari, sampai, jarak = "0.0667"] = process.argv.slice(2);

(async () => {
  const b = await chromium.launch({ channel: "msedge", headless: true, args: ["--allow-file-access-from-files"] });
  try {
    const h = await b.newPage();
    // Halamannya berkas sungguhan, karena halaman kosong tidak boleh membuka berkas lain.
    const halaman = path.resolve(hasil) + ".html";
    fs.writeFileSync(halaman, "<video muted></video>");
    await h.goto(pathToFileURL(halaman).href);
    fs.unlinkSync(halaman);
    const alamat = pathToFileURL(path.resolve(video)).href;
    const suara = await h.evaluate(async (a) => {
      try {
        const isi = await (await fetch(a)).arrayBuffer();
        const q = await new OfflineAudioContext(2, 48000, 48000).decodeAudioData(isi);
        const d = q.getChannelData(0), n = Math.floor(q.sampleRate / 10), puncak = [];
        for (let i = 0; i < d.length; i += n) puncak.push(+d.subarray(i, i + n).reduce((m, x) => Math.max(m, Math.abs(x)), 0).toFixed(3));
        return puncak;
      } catch { return []; }
    }, alamat);
    const awal = suara.findIndex((x) => x > 0.02);
    const t0 = dari !== undefined ? +dari : Math.max(0, awal / 10 - 0.1);
    const lembar = await h.evaluate(async ([a, t0, t1, d]) => {
      const v = document.querySelector("video");
      await new Promise((r, x) => { v.onloadeddata = r; v.onerror = () => x(new Error("videonya tidak terbaca")); v.src = a; });
      const waktu = []; for (let t = t0; t <= Math.min(t1, v.duration) && waktu.length < 40; t += d) waktu.push(t);
      const w = 960, tinggi = Math.round(w * v.videoHeight / v.videoWidth), c = document.createElement("canvas"), g = c.getContext("2d");
      c.width = w * 4; c.height = tinggi * Math.ceil(waktu.length / 4);
      g.font = "28px sans-serif";
      for (const [i, t] of waktu.entries()) {
        await new Promise((r) => { v.onseeked = r; v.currentTime = t + 0.001; });
        const x = i % 4 * w, y = Math.floor(i / 4) * tinggi;
        g.drawImage(v, x, y, w, tinggi); g.fillStyle = "red"; g.fillText(t.toFixed(2) + " s", x + 8, y + tinggi - 10);
      }
      return c.toDataURL("image/jpeg", 0.88);
    }, [alamat, t0, sampai !== undefined ? +sampai : t0 + 0.75, +jarak]);
    fs.writeFileSync(hasil, Buffer.from(lembar.split(",")[1], "base64"));
    console.log(JSON.stringify({ lembar: path.resolve(hasil), dari: +t0.toFixed(2), suaraMulai: awal < 0 ? null : awal / 10, puncakPer100ms: suara }));
  } finally { await b.close(); }
})().catch((e) => { console.error(String(e.message || e)); process.exit(1); });
