// Dashboard: membaca data dari server kecil di komputer sendiri dan menggambarnya. Tanpa kerangka kerja.
import { tulisan } from "/web/pustaka-tulisan.js";

const KUNCI = document.querySelector("meta[name=kunci]").content;
const $ = (s, akar = document) => akar.querySelector(s);
const isi = $("#isi"), penampil = $("#penampil"), kotak = $("#kotak");
const HALAMAN = [
  ["ringkasan", "Ringkasan"], ["progres", "Progres"], ["rancangan", "Pilihan dan rancangan"], ["dokumen", "Dokumen"],
  ["aset", "Aset"], ["hasil", "Hasil"], ["kualitas", "Kualitas"], ["peluncuran", "Peluncuran"],
  ["setelah-rilis", "Setelah rilis"], ["riwayat", "Riwayat"],
];
let proyek = null, terakhir = "", sidik = "", putus = false, tertunda = false, nomorMuat = 0, baru = true;

// ---------- pembantu ----------

function h(tag, isian, ...anak) {
  const [nama, ...kelas] = tag.split(".");
  const e = document.createElement(nama || "div");
  if (kelas.length) e.className = kelas.join(" ");
  for (const [k, v] of Object.entries(isian ?? {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (k === "style") for (const [a, b] of Object.entries(v)) e.style.setProperty(a, b);
    else if (k in e && typeof v !== "string") e[k] = v;
    else e.setAttribute(k, v === true ? "" : v);
  }
  e.append(...anak.flat(4).filter((x) => x !== null && x !== undefined && x !== false && x !== ""));
  return e;
}

const jalurUrl = (j) => j.split("/").map(encodeURIComponent).join("/");
const urlBerkas = (f) => `/berkas/${proyek.id}/${jalurUrl(f.jalur)}?v=${f.versi}`;
const rute = (halaman, isian) => {
  const q = new URLSearchParams(Object.entries(isian ?? {}).filter(([, v]) => v)).toString();
  return `#/${proyek.id}/${halaman}${q ? `?${q}` : ""}`;
};
const ukuran = (b) => (b >= 1e9 ? `${(b / 1e9).toFixed(1)} GB` : b >= 1e6 ? `${(b / 1e6).toFixed(1)} MB` : `${Math.max(1, Math.round(b / 1e3))} KB`).replace(".", ",");
const tanggal = (w, jam = true) => new Date(w).toLocaleString("id-ID", { dateStyle: "long", ...(jam && { timeStyle: "short" }) });
const besarAwal = (s) => s && s[0].toUpperCase() + s.slice(1);

function lalu(w) {
  const d = (Date.now() - new Date(w)) / 1000;
  if (d < 60) return "baru saja";
  if (d < 3600) return `${Math.floor(d / 60)} menit lalu`;
  if (d < 86400) return `${Math.floor(d / 3600)} jam lalu`;
  return `${Math.floor(d / 86400)} hari lalu`;
}
const waktu = (w) => h("time", { datetime: w, title: tanggal(w), "data-lalu": w }, lalu(w));
setInterval(() => document.querySelectorAll("[data-lalu]").forEach((e) => (e.textContent = lalu(e.dataset.lalu))), 20000);

let jedaPesan;
function pesan(teks) {
  const e = $("#pesan");
  e.textContent = teks;
  e.classList.add("tampak");
  clearTimeout(jedaPesan);
  jedaPesan = setTimeout(() => e.classList.remove("tampak"), 3200);
}

async function salin(teks, kabar = "Tersalin") {
  try {
    await navigator.clipboard.writeText(teks);
  } catch {
    const t = h("textarea", { style: { position: "fixed", opacity: 0 } });
    (penampil.open ? penampil : kotak.open ? kotak : document.body).append(t);
    t.value = teks;
    t.select();
    document.execCommand("copy");
    t.remove();
  }
  pesan(kabar);
}

async function ambil(alamat) {
  const r = await fetch(alamat, { cache: "no-store" });
  const d = await r.json();
  if (!r.ok) throw Object.assign(new Error(d.galat), { dariServer: true });
  return d;
}

async function kirim(alamat, data) {
  const r = await fetch(alamat, { method: "POST", headers: { "Content-Type": "application/json", "X-Kunci": KUNCI }, body: JSON.stringify(data) });
  const d = await r.json().catch(() => ({ galat: "Halaman ini sudah usang. Muat ulang, lalu coba lagi." }));
  if (!r.ok) throw new Error(d.galat);
  return d;
}

/** Markdown dari dokumen proyek. `dari` adalah jalur dokumennya, supaya tautan relatifnya benar. */
function md(teks, { dari = "docs/studio/STATUS.md", sebaris = false } = {}) {
  const e = h(sebaris ? "span.tulisan" : ".tulisan", {}, tulisan(teks ?? "", sebaris));
  const mutlak = (t) => {
    const u = [];
    for (const b of `${dari.replace(/[^/]*$/, "")}${decodeURIComponent(t.split(/[?#]/)[0])}`.split("/")) b === ".." ? u.pop() : b && b !== "." && u.push(b);
    return u.join("/");
  };
  for (const a of e.querySelectorAll("a")) {
    const t = a.getAttribute("href") ?? "";
    if (/^https?:/i.test(t)) Object.assign(a, { target: "_blank", rel: "noreferrer noopener" });
    else if (/^[a-z][a-z0-9+.-]*:/i.test(t) || t.startsWith("//")) a.removeAttribute("href");
    else if (t.startsWith("#")) a.removeAttribute("href");
    else if (/\.(md|txt|json|csv)([?#]|$)/i.test(t)) a.href = rute("dokumen", { berkas: mutlak(t) });
    else if (t) {
      const j = mutlak(t);
      a.href = "#";
      a.addEventListener("click", (x) => { x.preventDefault(); bukaJalur(j); });
    }
  }
  for (const g of e.querySelectorAll("img")) {
    const t = g.getAttribute("src") ?? "";
    if (/^[a-z][a-z0-9+.-]*:|^\/\//i.test(t)) g.replaceWith(`[gambar dari internet tidak dimuat: ${g.alt}]`);
    else { g.src = `/berkas/${proyek.id}/${jalurUrl(mutlak(t))}`; g.loading = "lazy"; }
  }
  for (const t of e.querySelectorAll("table")) { const b = h(".gulir"); t.replaceWith(b); b.append(t); }
  for (const p of e.querySelectorAll("pre")) {
    const b = h(".salinan"), teksnya = p.textContent.replace(/\n$/, "");
    p.replaceWith(b);
    b.append(p, h("button", { type: "button", onclick: () => salin(teksnya) }, "Salin"));
  }
  return e;
}
const baris = (teks) => md(teks, { sebaris: true });

const bagian = (judul, ...anak) => h("section", {}, h("h2", {}, judul), ...anak);
const sunyi = (teks) => h("p.sunyi", {}, teks);
const cap = (teks, macam = "") => h(`span.cap${macam && `.${macam}`}`, {}, teks);
const tabelData = (t) => h(".gulir", {}, h("table", {},
  h("thead", {}, h("tr", {}, t.kepala.map((k) => h("th", {}, k)))),
  h("tbody", {}, t.baris.map((b) => h("tr", {}, b.map((s) => h("td", {}, baris(s))))))));
const perintah = (teks, label) => h("button", { type: "button", onclick: () => salin(teks, "Tersalin. Tempel di sesi aktif.") }, label ?? "Salin ", h("code", {}, teks));

function kepala(judul, keterangan, ...kanan) {
  return h("div.kepala", {}, h("div", { style: { display: "grid", gap: "8px" } }, h("h1", {}, judul), keterangan && h("p.redup", {}, keterangan)), h(".deret", {}, kanan));
}

function tangga(tahap, ke, tanggalnya = {}, mini = false) {
  return h(`ol.tangga${mini ? ".mini" : ""}`, { "aria-label": "Tahap proyek" }, tahap.map((t, i) =>
    h(`li${i < ke ? ".lewat" : i === ke ? ".kini" : ""}`, { style: { "--n": i }, "aria-current": i === ke && "step", title: tanggalnya[t] ? `${t}, lulus ${tanggalnya[t]}` : t },
      h("span", {}, ["Tanya ide", "Pilih arah", "Rancangan"][i] ?? besarAwal(t.replace(/^\d /, "")), tanggalnya[t] && h("span.lulus", {}, h("br"), tanggalnya[t])))));
}

function batang(p) {
  if (p.persen === null) return sunyi("Belum ada tugas di BACKLOG.md, jadi belum ada persentasenya.");
  const tanpa = p.selesai - p.terbukti;
  return h("div", { style: { display: "grid", gap: "7px" } },
    h("p", {}, h("strong", {}, `${p.persen}%`), ` selesai dengan bukti: ${p.terbukti} dari ${p.total} tugas`),
    h(".batang", { role: "progressbar", "aria-valuenow": p.persen, "aria-valuemin": 0, "aria-valuemax": 100, "aria-label": "Tugas selesai dengan bukti" }, h("i", { style: { width: `${p.persen}%` } })),
    tanpa > 0 && h("p.kecil.redup", {}, `${tanpa} tugas ditandai selesai tetapi belum punya bukti, jadi belum dihitung.`));
}

// ---------- berkas: penampil, catatan, lokasi ----------

const tombolCatatan = (tentang, label = "Beri catatan") => !proyek.baca_saja && h("button", { type: "button", onclick: () => tulisCatatan(tentang) }, label);
const tombolLokasi = (jalur) => [
  h("button", { type: "button", onclick: () => kirim(`/api/${proyek.id}/lokasi`, { berkas: jalur }).then((d) => pesan(d.pesan), (e) => pesan(e.message)) }, "Buka lokasinya"),
  h("button.polos", { type: "button", onclick: () => salin(`${proyek.folder}\\${jalur.replaceAll("/", "\\")}`, "Lokasi tersalin") }, "Salin lokasi"),
];

function tulisCatatan(tentang) {
  const ruang = h("textarea", { id: "teks-catatan", required: true, maxLength: 5000, placeholder: "Misalnya: tombolnya terlalu kecil di HP" });
  const salah = h("p", { role: "alert", style: { color: "var(--bahaya)" } });
  const simpan = h("button.utama", { type: "submit" }, "Simpan catatan");
  kotak.replaceChildren(h("form", {
    onsubmit: async (e) => {
      e.preventDefault();
      simpan.disabled = true;
      try {
        const d = await kirim(`/api/${proyek.id}/catatan`, { teks: ruang.value, tentang });
        kotak.close();
        pesan(`Tersimpan sebagai ${d.nomor} di CATATAN.md`);
        periksa();
      } catch (g) {
        salah.textContent = g.message;
      }
      simpan.disabled = false;
    },
  }, h("h2", {}, "Beri catatan"), h("p.redup", {}, "Tentang: ", baris(tentang)),
  h("label", { for: "teks-catatan" }, "Apa yang ingin diubah?"), ruang, salah,
  h("p.kecil.redup", {}, "Agent mengerjakannya saat kamu memanggil ", h("code", {}, "/roblox-autopilot-horor:revisi"), "."),
  h(".deret", {}, simpan, h("button", { type: "button", onclick: () => kotak.close() }, "Batal"))));
  kotak.showModal();
  ruang.focus();
}

let tutupIsi = null, nomorTampil = 0;
function kosongkanPenampil() {
  nomorTampil++;
  tutupIsi?.();
  tutupIsi = null;
  penampil.replaceChildren();
}
penampil.addEventListener("close", kosongkanPenampil);
for (const d of [penampil, kotak]) d.addEventListener("click", (e) => e.target === d && d.close());

/** Buka satu berkas besar-besar. `daftar` dipakai untuk tombol sebelumnya dan berikutnya. */
function tampilkan(f, { judul, rinci, daftar = [] } = {}) {
  kosongkanPenampil();
  const nomor = nomorTampil, kanvas = h(".kanvas"), alat = h(".deret");
  const i = daftar.findIndex((x) => x.f.jalur === f.jalur);
  const geser = (n) => { const x = daftar[(i + n + daftar.length) % daftar.length]; tampilkan(x.f, { ...x, daftar }); };
  penampil.replaceChildren(
    h("header", {}, h("h2", {}, judul ?? f.nama), h(".deret", {},
      daftar.length > 1 && i >= 0 && [h("button", { type: "button", onclick: () => geser(-1) }, "Sebelumnya"), h("button", { type: "button", onclick: () => geser(1) }, "Berikutnya")],
      h("button", { type: "button", onclick: () => penampil.close() }, "Tutup"))),
    kanvas,
    h("footer", {}, h("div", {}, h("p", {}, h("code", {}, f.jalur), ` ${ukuran(f.ukuran)}, diubah `, waktu(f.diubah)), rinci && h("p.kecil", {}, rinci)),
      h(".deret", {}, alat, tombolCatatan(`\`${f.jalur}\``), tombolLokasi(f.jalur))));
  if (f.macam === "gambar") kanvas.append(h("img", { src: urlBerkas(f), alt: judul ?? f.nama }));
  else if (f.macam === "video") kanvas.append(h("video", { src: urlBerkas(f), controls: true, autoplay: true, loop: true }));
  else if (f.macam === "audio") kanvas.append(h("audio", { src: urlBerkas(f), controls: true, autoplay: true }));
  else if (f.macam === "halaman") {
    const alamat = proyek.prototipe + jalurUrl(f.jalur);
    // Alamat berbeda dari dashboard, ditambah sandbox: prototipe tidak bisa mengubah atau mengirim apa pun.
    const b = h("iframe", { src: alamat, title: judul ?? f.nama, sandbox: "allow-scripts allow-same-origin allow-modals allow-pointer-lock", referrerpolicy: "no-referrer" });
    kanvas.append(b);
    alat.append(h("button", { type: "button", "aria-pressed": "false", onclick: (e) => { const hp = b.classList.toggle("hp"); e.target.setAttribute("aria-pressed", hp); e.target.textContent = hp ? "Lihat penuh" : "Lihat seukuran HP"; } }, "Lihat seukuran HP"),
      h("a.tombol", { href: alamat, target: "_blank", rel: "noopener noreferrer" }, "Buka di tab sendiri"));
  } else if (f.macam === "model") {
    const k = h("canvas", { "aria-label": `Model 3D ${judul ?? f.nama}. Seret untuk memutar, gulir untuk mendekat.` }), tunggu = h("p.redup", {}, "Memuat model...");
    kanvas.append(k, tunggu);
    import("/web/pustaka-3d.js").then((m) => (nomor === nomorTampil ? m.tampilkan(k, urlBerkas(f)) : null)).then((m) => {
      if (!m) return;
      if (nomor !== nomorTampil) return m.tutup();
      tutupIsi = m.tutup;
      tunggu.remove();
      alat.append(h("span.redup", {}, `${m.segitiga.toLocaleString("id-ID")} segitiga`));
      if (m.gerak.length) {
        alat.append(h("label", {}, "Gerak ", h("select", { onchange: (e) => m.mainkan(e.target.value) }, h("option", { value: "" }, "diam"), m.gerak.map((g) => h("option", { value: g }, g)))));
        m.mainkan(m.gerak[0]);
        $("select", alat).value = m.gerak[0];
      }
    }).catch((e) => { console.warn(e); if (nomor === nomorTampil) tunggu.textContent = "Model ini tidak bisa ditampilkan di browser. Buka lokasinya, lalu lihat di Blender."; });
  }
  if (!penampil.open) penampil.showModal();
}

/** Tautan di dokumen ke berkas yang bukan dokumen. */
async function bukaJalur(jalur) {
  try {
    const { data } = await ambil(`/api/${proyek.id}/aset`);
    const h1 = await ambil(`/api/${proyek.id}/rancangan`), h2 = await ambil(`/api/${proyek.id}/hasil`);
    const semua = [...data.aset.map((a) => a.berkas), ...Object.values(h1.data.kelompok).flatMap((k) => [...k.halaman, ...k.media]), ...h1.data.lain, ...h2.data.kelompok.flatMap((k) => k.berkas)];
    const f = semua.find((x) => x?.jalur === jalur);
    f ? tampilkan(f) : pesan("Berkas itu tidak ada, atau tidak bisa ditampilkan di sini.");
  } catch (e) {
    pesan(e.message);
  }
}

document.addEventListener("play", (e) => {
  for (const m of document.querySelectorAll("audio, video")) if (m !== e.target && !m.muted) m.pause();
}, true);

const gambarModel = new Map();
const pengintip = new IntersectionObserver((x) => {
  for (const { isIntersecting, target } of x) {
    if (!isIntersecting) continue;
    pengintip.unobserve(target);
    const url = target.dataset.model;
    if (!gambarModel.has(url)) gambarModel.set(url, import("/web/pustaka-3d.js").then((m) => m.cuplikan(url)));
    gambarModel.get(url).then((g) => target.replaceChildren(h("img", { src: g, alt: "" }), cap("3D")), () => target.replaceChildren("Tidak bisa ditampilkan", cap("3D")));
  }
}, { rootMargin: "200px" });

function bingkai(f, pilihan = {}) {
  const buka = () => tampilkan(f, pilihan), nama = pilihan.judul ?? f.nama;
  if (f.macam === "audio") return h(".bidang.nada", {}, h("audio", { src: urlBerkas(f), controls: true, preload: "none", "aria-label": nama }));
  const b = h("button.bidang", { type: "button", onclick: buka, "aria-label": `Buka ${nama}` });
  if (f.macam === "gambar") b.append(h("img", { src: urlBerkas(f), alt: "", loading: "lazy", decoding: "async" }));
  else if (f.macam === "video") b.append(h("video", { src: urlBerkas(f), preload: "metadata", muted: true, playsInline: true, tabindex: "-1" }), cap("Video"));
  else if (f.macam === "model") {
    const url = urlBerkas(f);
    b.dataset.model = url;
    b.append("Menyiapkan gambar");
    pengintip.observe(b);
  } else b.append(f.nama);
  return b;
}

/** Galeri yang menambah isi saat digulir, supaya ratusan aset tetap ringan. */
function galeri(daftar, buat, sekali = 48) {
  const wadah = h(".galeri"), ujung = h("div", { style: { height: "1px" } });
  let n = 0;
  const tambah = () => { wadah.append(...daftar.slice(n, n + sekali).map(buat)); n += sekali; if (n >= daftar.length) { mata.disconnect(); ujung.remove(); } };
  const mata = new IntersectionObserver((x) => x.some((y) => y.isIntersecting) && tambah(), { rootMargin: "600px" });
  tambah();
  if (n < daftar.length) mata.observe(ujung);
  return h("div", {}, wadah, ujung);
}

function galeriBerkas(daftar, keterangan = () => "") {
  const semua = daftar.map((f) => ({ f, rinci: keterangan(f) }));
  return galeri(daftar, (f) => h("figure", {}, bingkai(f, { rinci: keterangan(f), daftar: semua.filter((x) => x.f.macam !== "audio") }),
    h("figcaption", {}, h("strong", {}, f.nama), keterangan(f) && h("span.kecil.redup", {}, keterangan(f)))));
}

// ---------- halaman ----------

function aktivitas(a) {
  const semua = [
    a.agent && { waktu: a.agent.waktu, teks: a.agent.kejadian },
    a.berkas && { waktu: a.berkas.waktu, teks: `berkas ${a.berkas.jalur.split("/").pop()} berubah` },
    a.commit && { waktu: a.commit.waktu, teks: `commit ${a.commit.kode}` },
  ].filter(Boolean).sort((x, y) => new Date(y.waktu) - new Date(x.waktu));
  return semua.length ? h("p.redup", {}, "Aktivitas terakhir ", waktu(semua[0].waktu), `: ${semua[0].teks}`) : h("p.redup", {}, "Belum ada aktivitas yang tercatat");
}

const warnaSeram = (t) => (/^lulus/i.test(t) ? "beres" : /^belum lulus/i.test(t) ? "bahaya" : /^menunggu/i.test(t) ? "waspada" : "");
/** Rating, bab, dan uji seram dari STATUS.md. Game yang STATUS.md-nya tidak punya baris itu tidak menampilkan apa-apa. */
function ciri(s) {
  const ada = [
    s.rating !== null && cap(s.rating ? s.rating.split(",")[0] : "Rating belum dipilih"),
    s.bab && cap(/^bab/i.test(s.bab) ? s.bab : `Bab ${s.bab}`),
    s.uji_seram !== null && cap(s.uji_seram ? `Uji seram: ${s.uji_seram}` : "Uji seram belum dimulai", warnaSeram(s.uji_seram)),
  ].filter(Boolean);
  return ada.length > 0 && h(".deret", {}, ada);
}

function halamanSemua({ proyek: semua, tahap }) {
  return [
    kepala("Semua game", semua.length ? `${semua.length} proyek terdaftar di komputer ini.` : ""),
    semua.length ? h(".rak", {}, semua.map((p) => p.hilang
      ? h(".game", {}, h("h2", {}, p.judul), h("p", {}, "Folder proyeknya tidak ditemukan. Mungkin dipindah atau diganti nama."), h("code", {}, p.folder))
      : h("a.game", { href: `#/${p.id}/ringkasan` },
        h(".atas", {}, p.ikon ? h("img.ikon", { src: `/berkas/${p.id}/${jalurUrl(p.ikon.jalur)}?v=${p.ikon.versi}`, alt: "" }) : h(".ikon", { "aria-hidden": "true" }, p.judul[0]),
          h("div", {}, h("h2", {}, p.judul), h("p.redup", {}, `Tahap: ${namaTahap(p.tahap)}`, p.baca_saja && ", baca saja"), ciri(p))),
        p.tahap_ke !== null && tangga(tahap, p.tahap_ke, {}, true),
        p.menunggu.length > 0 && h("p.tunggu", {}, p.menunggu.length === 1 ? "1 hal menunggu kamu" : `${p.menunggu.length} hal menunggu kamu`),
        batang(p.progres), h(".kecil", {}, aktivitas(p.aktivitas)))))
      : h("section", {}, sunyi("Belum ada game yang terdaftar. Game baru muncul di sini setelah kamu menjalankan perintah ini di folder kosong:"), h(".deret", {}, perintah("/roblox-autopilot-horor:ide"))),
  ];
}
const namaTahap = (t) => ({ A: "tanya ide", B: "pilih arah", C: "rancangan" })[t] ?? t;

function pemakaian(u) {
  if (!u) return h("p.redup", {}, "Pemakaian model belum terukur.");
  const angka = n => n == null ? "tidak dilaporkan" : n.toLocaleString("id-ID");
  return h("section", {}, h("h2", {}, `Pemakaian tercatat · ${u.utc_month} UTC`),
    h("p", {}, Object.entries(u.by_platform).map(([name, n]) => `${name} ${n == null ? "belum terukur" : angka(n)}`).join(" · "), " token termasuk cache. Data bisa belum lengkap."),
    h("p.kecil", {}, `Batas ${u.platform} · ${u.monthly_tokens ? angka(u.monthly_tokens) : "belum diatur"} token · anggaran bersama ${u.monthly_idr ? "Rp" + angka(u.monthly_idr) : "belum diatur"}`),
    u.groups.map(g => h("p.kecil", {}, `${g.platform} · ${g.role} · ${g.model} · ${g.billing} · masuk ${angka(g.input_tokens)} · keluar ${angka(g.output_tokens)} · cache baca ${angka(g.cache_read_input_tokens)} · tulis ${angka(g.cache_creation_input_tokens)}`)),
    h("p.redup", {}, u.estimated_api_idr == null ? "Estimasi API belum tersedia." : `Estimasi API Rp${angka(u.estimated_api_idr)}.`,
      u.reported_spend_idr != null && ` Pengeluaran dilaporkan Rp${angka(u.reported_spend_idr)}.`),
    u.skipped_records > 0 && h("p.peringatan", {}, "Sebagian data tidak dapat dibaca."));
}

function halamanRingkasan(d) {
  const codex = d.handoff?.platform === "codex";
  const command = text => codex && text ? text.replace("/roblox-autopilot-horor:", "Gunakan skill horor-") : text;
  const s = { ...d.status, perintah: command(d.status.perintah) };
  const tunggu = s.menunggu.map(x => ({ ...x, jawab: command(x.jawab) }));
  const m = !codex && d.aktivitas.menunggu;
  if (m) tunggu.unshift({ teks: `${m.pesan} Buka Claude Code untuk menjawabnya.`, jawab: "", sejak: m.sejak });
  const baru = d.catatan.filter((c) => !/^(selesai|ditolak)/.test(c.status));
  return [
    h("div", { style: { display: "grid", gap: "6px" } }, h("h1", {}, s.judul), !codex && aktivitas(d.aktivitas)),
    d.handoff && h("section", {}, h("h2", {}, "Studio · ", d.handoff.platform || "bebas"),
      h("p", {}, d.handoff.bound ? "Sesi terikat" : "Belum terikat", " · Checkpoint ", waktu(d.handoff.checkpoint.time),
        " · ", d.handoff.checkpoint.head.slice(0, 8), d.handoff.checkpoint.dirty ? " · perubahan lokal" : ""),
      d.handoff.capabilities && h("p.kecil", {}, "Terdeteksi lokal saat cek (belum membuktikan koneksi) · ",
        [...d.handoff.capabilities.detected, ...d.handoff.capabilities.configured].join(", ") || "tidak ada")),
    pemakaian(d.pemakaian),
    s.peringatan.map((p) => h("p.peringatan", {}, p)),
    tunggu.length ? h("section.giliran", {}, h("h2", {}, "Giliran kamu"), h("ul", {}, tunggu.map((x) => h("li", {}, md(x.teks),
      x.sejak && h("p.kecil", {}, "Menunggu sejak ", waktu(x.sejak)),
      x.jawab && h("button", { type: "button", onclick: () => salin(x.jawab, "Tersalin. Tempel di sesi aktif.") }, `Salin jawaban: ${x.jawab}`)))))
      : h("section", {}, h("h2", {}, "Tidak ada yang menunggu kamu"), s.perintah && h("p.redup", {}, "Kalau agent sedang berhenti, lanjutkan dengan perintah berikut di sesi aktif.")),
    h("section", {}, h("h2", {}, `Tahap sekarang: ${namaTahap(s.tahap)}`), ciri(s), s.langkah && h("p", {}, "Langkah terakhir: ", baris(s.langkah)),
      s.tahap_ke !== null && tangga(TAHAP, s.tahap_ke, tanggalTahap(s.riwayat_tahap)),
      batang(d.progres), s.perintah && h(".deret", {}, perintah(s.perintah, "Salin perintah berikutnya "))),
    h(".dua", {},
      bagian("Sedang dikerjakan", d.dikerjakan.length ? d.dikerjakan.map(kartuTugas) : s.sedang ? md(s.sedang) : sunyi("Tidak ada tugas yang tercatat sedang dikerjakan.")),
      bagian("Hasil terbaru", s.hasil ? md(s.hasil) : sunyi("Belum ada hasil yang tercatat.")),
      bagian("Hambatan", s.hambatan || d.terhambat.length ? [s.hambatan && md(s.hambatan), d.terhambat.map(kartuTugas)] : sunyi("Tidak ada hambatan yang tercatat.")),
      bagian("Belum diuji", s.belum_diuji ? h("div", {}, cap("Belum terbukti", "waspada"), md(s.belum_diuji)) : sunyi("Tidak ada catatan tentang yang belum diuji.")),
      s.berikutnya && bagian("Berikutnya", md(s.berikutnya))),
    h("section", {}, h(".kepala", {}, h("h2", {}, "Catatan kamu"), tombolCatatan("umum", "Tulis catatan umum")),
      baru.length > 0 && h(".deret", {}, `${baru.length} belum dikerjakan.`, perintah(command("/roblox-autopilot-horor:revisi"))),
      d.catatan.length ? h("div", {}, d.catatan.map((c) => h("details.lipat", { "data-kunci": c.nomor }, h("summary", {}, `${c.nomor} ${c.judul} `, cap(c.status, /^selesai/.test(c.status) ? "beres" : /^baru/.test(c.status) ? "waspada" : "")),
        h("div", {}, h("p.redup.kecil", {}, "Tentang ", baris(c.tentang), `, ${c.dibuat}`), h("p", { style: { "white-space": "pre-wrap" } }, c.isi), c.jawaban && h("p", {}, h("strong", {}, "Jawaban agent: "), baris(c.jawaban))))))
        : sunyi(proyek.baca_saja ? "Proyek ini terdaftar baca saja, jadi catatan tidak bisa ditambahkan dari sini." : "Belum ada catatan. Kamu bisa memberi catatan pada layar, aset, atau tugas mana pun.")),
    s.mentah && h("details.lipat", { "data-kunci": "mentah" }, h("summary", {}, "Isi STATUS.md apa adanya"), h("div", {}, md(s.mentah))),
  ];
}
let TAHAP = [];
const tanggalTahap = (t) => Object.fromEntries((t?.baris ?? []).map((b) => [TAHAP.find((x) => x.toLowerCase() === b[0].toLowerCase()) ?? b[0], b[1]]));

function kartuTugas(t) {
  const isian = [
    ["Tahap", t.tahap && baris(t.tahap)], ["Setelah", t.setelah && baris(t.setelah)],
    ["Akses", t.akses && baris(t.akses)], ["Pemilik", t.pemilik && baris(t.pemilik)], ["Pemeriksa", t.pemeriksa && baris(t.pemeriksa)], ["Selesai jika", t.selesai_jika && baris(t.selesai_jika)], ["Hambatan", t.hambatan && baris(t.hambatan)],
    ["Bukti", (t.bukti || t.berkas.length > 0) && [t.bukti && baris(t.bukti), h(".galeri", { style: { "margin-top": "8px" } }, t.berkas.filter((f) => ["gambar", "video", "audio", "model"].includes(f.macam)).map((f) => bingkai(f)))]],
    ["Belum diuji", t.belum_diuji && baris(t.belum_diuji)],
    ["Commit", t.commit.length > 0 && t.commit.map((c) => h("div", {}, h("code", {}, c.kode), ` ${c.pesan}, `, waktu(c.waktu)))],
  ].filter(([, v]) => v);
  const sebut = t.nomor ? `tugas ${t.nomor}, ${t.nama.slice(0, 120)}` : `tugas ${t.nama.slice(0, 160)}`;
  return h("details.tugas", { "data-kunci": `t${t.nomor}${t.nama}` },
    h("summary", {}, h("span", {}, t.nomor && h("strong", {}, `${t.nomor} `), baris(t.nama)),
      (t.kolom === "selesai" && !t.bukti || t.belum_diuji || t.nanti) && h("span.deret", {}, t.kolom === "selesai" && !t.bukti && cap("belum ada bukti", "waspada"), t.belum_diuji && cap("ada yang belum diuji", "waspada"), t.nanti && cap("nanti"))),
    h("dl", {}, isian.map(([k, v]) => h("div", {}, h("dt", {}, k), h("dd", {}, v))), h(".deret", {}, tombolCatatan(sebut))));
}

function halamanProgres(d) {
  TAHAP = d.tahap;
  const kolom = [["menunggu", "Menunggu"], ["dikerjakan", "Dikerjakan"], ["terhambat", "Terhambat"], ["selesai", "Selesai"]];
  return [
    kepala("Progres", `Tahap sekarang: ${namaTahap(d.tahap_teks)}`),
    batang(d.progres),
    bagian("Garis waktu tahap", d.tahap_ke !== null && tangga(d.tahap, d.tahap_ke, tanggalTahap(d.riwayat_tahap)),
      d.riwayat_tahap?.baris.length ? tabelData(d.riwayat_tahap) : sunyi("Belum ada tahap yang lulus.")),
    h("section", {}, h("h2", {}, "Papan tugas"),
      d.mentah ? [h("p.peringatan", {}, "BACKLOG.md tidak memakai susunan yang dikenali, jadi isinya ditampilkan apa adanya."), md(d.mentah, { dari: "docs/studio/BACKLOG.md" })]
        : !d.ada ? sunyi("BACKLOG.md belum ada di proyek ini.")
          : h(".papan", {}, kolom.map(([k, nama]) => {
            const t = d.tugas.filter((x) => x.kolom === k), sisa = t.slice(12);
            return h(`section.${k}`, {}, h("h3", {}, nama, h("span", {}, String(t.length))), t.slice(0, 12).map(kartuTugas), !t.length && sunyi("Kosong"),
              sisa.length > 0 && h("button.polos", { type: "button", onclick: (e) => e.target.replaceWith(...sisa.map(kartuTugas)) }, `Tampilkan ${sisa.length} lagi`));
          }))),
  ];
}

function halamanRancangan(d) {
  const kelompok = Object.values(d.kelompok).filter((k) => k.halaman.length + k.media.length);
  return [
    kepala("Pilihan dan rancangan", "Halaman yang kamu lihat sebelum menyetujui. Persetujuannya tetap dijawab di sesi aktif."),
    d.persetujuan.length > 0 && h("dl.dua", {}, d.persetujuan.map((p) => h("div", {}, h("dt", {}, p.nama), h("dd", {}, p.sudah ? [cap("disetujui", "beres"), " ", baris(p.nilai)] : cap("belum disetujui"))))),
    kelompok.length ? kelompok.map((k) => bagian(k.arti,
      k.halaman.map((f) => h(".deret", {}, h("button.utama", { type: "button", onclick: () => tampilkan(f, { judul: f.nama === "index.html" ? k.arti : f.nama }) }, `Buka ${f.nama === "index.html" ? `halaman ${k.arti.toLowerCase()}` : f.nama}`), h("span.kecil.redup", {}, "Diubah ", waktu(f.diubah)))),
      k.media.length > 0 && galeriBerkas(k.media)))
      : sunyi("Belum ada halaman pilihan atau rancangan. Halaman pilihan muncul di langkah B, dan galeri lengkapnya di langkah C dari perintah ide."),
    d.lain.length > 0 && bagian("Halaman lain", h(".deret", {}, d.lain.map((f) => h("button", { type: "button", onclick: () => tampilkan(f) }, f.nama)))),
    d.blueprint && bagian("Blueprint", md(d.blueprint, { dari: "docs/studio/BLUEPRINT.md" })),
  ];
}

const dokumenDipilih = (d, q) => q.get("berkas") ?? d.dokumen.find((x) => x.macam !== "halaman")?.jalur;

function halamanDokumen(d, q, f) {
  const pilih = dokumenDipilih(d, q);
  if (!d.dokumen.length) return [kepala("Dokumen"), sunyi("Belum ada dokumen di docs/studio.")];
  let baca;
  if (f.galat) baca = h("p.peringatan", {}, f.galat);
  else {
    const isinya = f.macam === "dokumen" ? md(f.isi, { dari: f.jalur }) : h("pre.tulisan", { style: { "white-space": "pre-wrap" } }, f.isi);
    const judul = [...isinya.querySelectorAll("h2, h3")];
    judul.forEach((j, i) => (j.id = `j${i}`));
    baca = h("article", { style: { display: "grid", gap: "18px", "grid-template-columns": "minmax(0, 1fr)" } },
      h(".deret", {}, h("code", {}, f.jalur), h("span.kecil.redup", {}, "Diubah ", waktu(f.diubah)), tombolLokasi(f.jalur), tombolCatatan(`\`${f.jalur}\``)),
      f.peringatan && h("p.peringatan", {}, f.peringatan),
      judul.length > 2 && h("details.daftar-isi", { open: true, "data-kunci": `isi${f.jalur}` }, h("summary", {}, "Daftar isi"), h("ol", {}, judul.filter((j) => j.tagName === "H2").map((j) =>
        h("li", {}, h("a", { href: location.hash, onclick: (e) => { e.preventDefault(); j.scrollIntoView(); } }, j.textContent))))),
      isinya);
  }
  const rak = {};
  for (const x of d.dokumen) (rak[x.jalur.split("/").slice(2, -1).join("/")] ??= []).push(x);
  return [
    kepala("Dokumen", "Semua isi docs/studio."),
    h(".baca", {}, h("nav.rak-dokumen", { "aria-label": "Daftar dokumen" }, Object.entries(rak).map(([map, x]) => [map && h("h3", {}, map), x.map((f) =>
      f.macam === "halaman" ? h("a", { href: "#", onclick: (e) => { e.preventDefault(); tampilkan(f); } }, `${f.nama} (halaman)`)
        : h("a", { href: rute("dokumen", { berkas: f.jalur }), "aria-current": f.jalur === pilih && "page", title: f.judul }, f.nama, f.belum_diisi && h("span.kecil.redup", {}, " belum diisi")))])), baca),
  ];
}

function halamanAset(d, q) {
  const saring = Object.fromEntries(["jenis", "status", "alat", "kata"].map((k) => [k, q.get(k) ?? ""]));
  const pilihan = (k, nama) => h("label", {}, nama, h("select", { "data-kunci": `s${k}`, onchange: (e) => ganti(k, e.target.value) }, h("option", { value: "" }, "Semua"),
    [...new Set(d.aset.map((a) => a[k]))].sort().map((v) => h("option", { value: v, selected: v === saring[k] }, `${besarAwal(v)} (${d.aset.filter((a) => a[k] === v).length})`))));
  const ganti = (k, v) => { saring[k] = v; history.replaceState(null, "", rute("aset", saring)); gambarUlang(); };
  const wadah = h("div"), jumlah = h("p.redup", { role: "status" });
  function gambarUlang() {
    const kata = saring.kata.toLowerCase().split(/\s+/).filter(Boolean);
    const cocok = d.aset.filter((a) => ["jenis", "status", "alat"].every((k) => !saring[k] || a[k] === saring[k])
      && kata.every((x) => `${a.nama} ${a.jenis} ${a.alat} ${a.dipakai} ${a.id_roblox} ${a.berkas?.jalur ?? ""}`.toLowerCase().includes(x)));
    jumlah.textContent = `${cocok.length} dari ${d.aset.length} aset`;
    const rinci = (a) => [a.id_roblox && `ID Roblox ${a.id_roblox}.`, a.dipakai && `Dipakai oleh ${a.dipakai}.`, a.didapat && `Didapat: ${a.didapat}.`, a.lisensi && `Lisensi: ${a.lisensi}.`, a.sumber.length && `Sumber: ${a.sumber.join(", ")}.`].filter(Boolean).join(" ");
    const buka = cocok.filter((a) => a.berkas && a.berkas.macam !== "audio").map((a) => ({ f: a.berkas, judul: a.nama, rinci: rinci(a) }));
    wadah.replaceChildren(cocok.length ? galeri(cocok, (a) => h("figure", {},
      a.berkas ? bingkai(a.berkas, { judul: a.nama, rinci: rinci(a), daftar: buka }) : h(".bidang", {}, a.hilang ? "Berkas tidak ditemukan" : a.status === "rencana" ? "Belum dibuat" : "Tidak ada berkas ekspor tersendiri"),
      h("figcaption", {}, h("strong", {}, a.nama), h("span.kecil.redup", {}, `${besarAwal(a.jenis)}, ${a.alat === "tidak tercatat" ? "alat tidak tercatat" : a.alat}`),
        h("span.deret", {}, cap(a.hilang ? "berkas hilang" : a.status, a.hilang ? "bahaya" : /^(belum|rencana|dikerjakan)/.test(a.status) ? "waspada" : ""), a.berkas?.macam === "audio" && [tombolLokasi(a.berkas.jalur)[0], tombolCatatan(`\`${a.berkas.jalur}\``)])))) : sunyi("Tidak ada aset yang cocok. Ubah saringannya."));
  }
  if (!d.aset.length) return [kepala("Aset"), sunyi("Belum ada aset. Aset muncul di sini begitu ada berkas di art-source atau baris di ASSETS.md.")];
  gambarUlang();
  return [
    kepala("Aset"),
    !d.ada_daftar && h("p.peringatan", {}, "ASSETS.md belum ada atau tidak punya tabel, jadi status dan alatnya tidak diketahui."),
    h(".saring", {}, pilihan("jenis", "Jenis"), pilihan("status", "Status"), pilihan("alat", "Alat"),
      h("label", {}, "Nama", h("input", { type: "search", value: saring.kata, "data-kunci": "skata", oninput: (e) => ganti("kata", e.target.value) })), jumlah),
    wadah,
    d.sumber.length > 0 && h("details.lipat", { "data-kunci": "sumber" }, h("summary", {}, `${d.sumber.length} berkas sumber yang bisa diedit`), h("div", {}, d.sumber.map((f) => h(".deret", {}, h("code", {}, f.jalur), h("span.kecil.redup", {}, ukuran(f.ukuran)), tombolLokasi(f.jalur)[0])))),
  ];
}

function halamanHasil(d) {
  const sisi = (f, teks) => h("figure", {}, bingkai(f, { judul: teks }), h("figcaption.kecil", {}, teks));
  return [
    kepala("Hasil", "Tangkapan layar dan klip dari game, bukan gambar konsep."),
    d.banding.length > 0 && bagian("Rancangan dan hasil jadi", d.banding.map((b) => h("div", { style: { display: "grid", gap: "8px" } }, h("h3", {}, `${b.nomor}, ${b.tahap}`), h(".banding", {}, sisi(b.rancangan, "Rancangan yang disetujui"), sisi(b.jadi, "Hasil di game")), h(".deret", {}, tombolCatatan(`layar ${b.nomor}, \`${b.jadi.jalur}\``))))),
    d.tanpa_hasil.length > 0 && h("details.lipat", { "data-kunci": "tanpa" }, h("summary", {}, `${d.tanpa_hasil.length} rancangan belum punya foto hasilnya`), h("div", {}, galeriBerkas(d.tanpa_hasil.map((x) => x.rancangan)))),
    d.kelompok.map((k) => bagian(besarAwal(k.tahap), galeriBerkas(k.berkas, (f) => f.tugas))),
    !d.kelompok.length && sunyi("Belum ada tangkapan layar atau klip. Bukti tiap tugas muncul di sini setelah agent menyimpannya di docs/studio/bukti."),
  ];
}

/** Yang menilai seram adalah orang. Di sini hanya jawaban mereka, yang dihitung di PLAYTEST.md. */
function bagianSeram({ keadaan, putaran }) {
  return bagian("Uji seram",
    h("p", {}, cap(keadaan || "belum dimulai", warnaSeram(keadaan ?? "")), " Yang menilai hanya orang yang belum pernah melihat gamenya, bukan agent."),
    putaran.length ? putaran.map((p, i) => h("details.lipat", { "data-kunci": `seram${p.nomor}`, open: i === 0 },
      h("summary", {}, `Putaran ${p.nomor} `, cap(p.putusan || "menunggu jawaban", p.putusan ? warnaSeram(p.putusan) : "waspada")),
      h("div", {}, p.versi && h("p.redup.kecil", {}, "Versi yang diuji: ", p.versi),
        p.isi ? md(p.isi) : sunyi("Belum ada jawaban yang dihitung. Cetak lembarnya, lalu kirim jawaban pengujinya ke sesi aktif."),
        h(".deret", {}, p.lembar && h("button", { type: "button", onclick: () => tampilkan(p.lembar, { judul: `Lembar uji seram putaran ${p.nomor}` }) }, "Buka lembar untuk dicetak"),
          p.jawaban && h("a", { href: rute("dokumen", { berkas: p.jawaban.jalur }) }, "Jawaban penguji")))))
      : sunyi("Belum ada putaran. Lembarnya dibuat setelah 10 sampai 15 menit pertama jadi dan lulus semua uji agent."));
}

function halamanKualitas(d) {
  const temuan = (l) => h("ul.temuan", {}, l.map((t) => h(`li${t.terbuka ? "" : ".beres-sudah"}`, {}, cap(t.berat, t.berat === "Berat" && t.terbuka ? "bahaya" : t.berat === "Sedang" && t.terbuka ? "waspada" : ""),
    h("div", {}, h("p", {}, baris(t.teks)), t.rinci && h("p.kecil.redup", { style: { "white-space": "pre-line" } }, t.rinci), h("p.kecil", {}, h("strong", {}, besarAwal(t.status)), ", dari ", h("a", { href: rute("dokumen", { berkas: t.dari }) }, t.dari.split("/").slice(-2).join("/")), " ", tombolCatatan(`temuan QA: ${t.teks.slice(0, 160)}`))))));
  const semua = d.laporan.flatMap((l) => l.temuan.map((t) => ({ ...t, dari: l.berkas.jalur })));
  const urut = ["Berat", "Sedang", "Ringan"].flatMap((b) => semua.filter((t) => t.berat === b));
  const buka = urut.filter((t) => t.terbuka), tutup = urut.filter((t) => !t.terbuka), cheat = d.laporan.filter((l) => l.cheat);
  const laporan = (l) => h(".deret", {}, cap(l.hasil, /^lulus/i.test(l.hasil) ? "beres" : /^tidak/i.test(l.hasil) ? "bahaya" : "waspada"), h("a", { href: rute("dokumen", { berkas: l.berkas.jalur }) }, l.berkas.jalur.replace("docs/studio/", "")), waktu(l.berkas.diubah), l.belum_diuji && h("span.kecil.redup", {}, "Belum diuji: ", baris(l.belum_diuji)));
  return [
    kepala("Kualitas"),
    bagianSeram(d.uji_seram),
    d.laporan.length ? bagian("Temuan QA", h("p", {}, buka.length ? `${buka.length} temuan masih terbuka, ${buka.filter((t) => t.berat === "Berat").length} di antaranya Berat.` : "Semua temuan yang tercatat sudah ditangani."), temuan(buka),
      tutup.length > 0 && h("details.lipat", { "data-kunci": "tutup" }, h("summary", {}, `${tutup.length} temuan sudah ditangani`), h("div", {}, temuan(tutup))), h("h3", {}, "Laporan"), d.laporan.map(laporan))
      : bagian("Temuan QA", d.lama.length ? [h("p.peringatan", {}, "Proyek ini belum punya laporan QA dengan susunan templat. Ini kalimat tentang QA dan kecurangan dari dokumennya."), h("ul.tulisan", {}, d.lama.map((x) => h("li", {}, baris(x.teks), h("span.kecil.redup", {}, ` (${x.dari})`))))] : sunyi("Belum ada laporan QA. Buat dengan /roblox-autopilot-horor:uji.")),
    bagian("Uji cheat", cheat.length ? cheat.map(laporan) : sunyi("Belum ada laporan uji cheat tersendiri.")),
    bagian("FPS dan memori per tahap", d.performa?.baris.length ? tabelData(d.performa) : sunyi("Belum ada angka performa yang tercatat di STATUS.md.")),
    bagian("Skor audit ketagihan", d.audit.length ? d.audit.map((a) => h("div", {}, a.skor && h("p", {}, h("strong", {}, `${a.skor} dari 100`), `, ${a.tingkat}`), a.keputusan && h("p", {}, `Keputusan: ${a.keputusan}`), a.batas && h("p", {}, `Batas belanja dan isi: ${a.batas}`), h("a", { href: rute("dokumen", { berkas: a.berkas.jalur }) }, a.berkas.nama))) : sunyi("Belum ada audit.")),
    bagian("Belum diuji", d.belum_diuji ? md(d.belum_diuji) : sunyi("Tidak ada catatan.")),
  ];
}

function halamanPeluncuran(d) {
  const kelompok = {};
  for (const l of d.langkah) (kelompok[l.bagian] ??= []).push(l);
  const sudah = d.langkah.filter((l) => l.centang).length;
  const langkah = (l) => h(`li${l.centang ? ".sudah" : ""}`, {},
    h("input", { type: "checkbox", id: `l${l.baris}`, checked: l.centang, disabled: proyek.baca_saja, onchange: async (e) => {
      const nilai = e.target.checked;
      e.target.disabled = true;
      try { pesan((await kirim(`/api/${proyek.id}/centang`, { baris: l.baris, teks: l.teks, nilai })).pesan); } catch (g) { e.target.checked = !nilai; pesan(g.message); }
      e.target.disabled = false;
      periksa();
    } }),
    h("div", {}, h("label", { for: `l${l.baris}` }, baris(l.teks)), l.isian.map(([k, v]) => h("p.kecil", {}, h("span.redup", {}, `${k}: `), baris(v)))));
  return [
    kepala("Peluncuran", "Agent menyiapkan bahannya. Mengunggah dan publish tetap kamu yang melakukan."),
    d.lama && [h("p.peringatan", {}, "Proyek ini belum punya folder peluncuran, jadi yang tampil RILIS.md dari docs/studio."), md(d.lama, { dari: "docs/studio/RILIS.md" })],
    d.media.length > 0 && bagian("Gambar dan video", galeriBerkas(d.media)),
    d.dokumen.map((x) => h("section", {}, md(x.isi, { dari: x.jalur }), h(".deret", {}, h("code", {}, x.jalur), tombolLokasi(x.jalur), tombolCatatan(`\`${x.jalur}\``)))),
    d.langkah.length > 0 && bagian("Langkah pemasangan", h("p", {}, `${sudah} dari ${d.langkah.length} langkah sudah dicentang.`, proyek.baca_saja && " Proyek ini baca saja, jadi centangnya tidak bisa diubah."),
      Object.entries(kelompok).map(([k, l]) => h("div", {}, h("h3", {}, k), h("ul.langkah", {}, l.map(langkah))))),
    d.pasang && h("details.lipat", { "data-kunci": "pasang" }, h("summary", {}, "PASANG.md lengkap, termasuk cara kembali kalau rilis bermasalah"), h("div", {}, md(d.pasang, { dari: "peluncuran/PASANG.md" }))),
    !d.lama && !d.langkah.length && !d.dokumen.length && !d.media.length && sunyi("Belum ada bahan peluncuran."),
  ];
}

function halamanSetelahRilis(d) {
  const tampil = (k, kosongnya) => (d.kosong[k] ? sunyi(kosongnya) : md(d[k], { dari: "docs/studio/RILIS.md" }));
  return [
    kepala("Setelah rilis", d.tahap_ke === 11 ? "Data terakhir yang tersimpan di proyek. Untuk angka terbaru, buka Creator Dashboard." : "Game ini belum tercatat terbit, jadi sebagian besar masih rencana."),
    d.lama ? [h("p.peringatan", {}, "RILIS.md memakai susunan yang berbeda dari templat, jadi isinya ditampilkan apa adanya."), md(d.lama, { dari: "docs/studio/RILIS.md" })] : [
      bagian("Data pemain terakhir", tampil("data", "Belum ada data pemain yang disimpan.")),
      bagian("Usulan update", tampil("usulan", "Belum ada usulan. Setelah game terbit, minta dengan /roblox-autopilot-horor:update.")),
      bagian("Rencana isi", tampil("rencana", "Belum ada rencana isi."))],
    d.pelajaran && bagian("Pelajaran dari game ini", md(d.pelajaran, { dari: "docs/studio/PELAJARAN.md" })),
  ];
}

function halamanRiwayat(d) {
  const hari = {};
  for (const c of d.commit) (hari[tanggal(c.waktu, false)] ??= []).push(c);
  return [
    kepala("Riwayat"),
    bagian("Keputusan", d.keputusan.length ? h("div", {}, d.keputusan.map((k, i) => h("details.lipat", { "data-kunci": k.judul, open: i === 0 }, h("summary", {}, k.judul), h("div", {}, md(k.isi, { dari: "docs/studio/KEPUTUSAN.md" }))))) : sunyi("Belum ada keputusan yang tercatat.")),
    bagian("Cadangan", d.cadangan.length ? h(".gulir", {}, h("table", {}, h("thead", {}, h("tr", {}, ["Tanggal", "Alasan", "Isi", "Ukuran", "Bisa dibuka?", "Lokasi"].map((x) => h("th", {}, x)))),
      h("tbody", {}, d.cadangan.map((c) => h("tr", {}, h("td", {}, tanggal(c.dibuat)), h("td", {}, c.alasan || "tidak ditulis"),
        h("td", {}, [`${c.jumlah.toLocaleString("id-ID")} berkas`, c.place && `${c.place} salinan place`, c.setelan && "setelan Roblox", c.tambahan && `${c.tambahan} folder tambahan`].filter(Boolean).join(", ")),
        h("td", {}, ukuran(c.ukuran)), h("td", {}, cap(c.status, c.terbukti ? "beres" : "waspada")), h("td", {}, h("code", {}, c.lokasi), h("br"), h("button.polos", { type: "button", onclick: () => salin(c.lokasi, "Lokasi tersalin") }, "Salin lokasi")))))))
      : sunyi(`Belum ada cadangan proyek ini di ${d.folder_cadangan}.`)),
    bagian("Perubahan", d.commit.length ? Object.entries(hari).map(([k, c], i) => h("details.lipat", { "data-kunci": k, open: i < 2 }, h("summary", {}, `${k}, ${c.length} perubahan`), h("div", {}, h("ul.commit", {}, c.map((x) => h("li", {}, h("code", {}, x.kode), h("span", {}, x.pesan)))))))
      : sunyi("Belum ada commit di repo Git proyek ini.")),
  ];
}

const GAMBAR = { ringkasan: halamanRingkasan, progres: halamanProgres, rancangan: halamanRancangan, dokumen: halamanDokumen, aset: halamanAset, hasil: halamanHasil, kualitas: halamanKualitas, peluncuran: halamanPeluncuran, "setelah-rilis": halamanSetelahRilis, riwayat: halamanRiwayat };

function halamanCari(kata, hasil) {
  const pola = kata.trim().split(/\s+/).map((k) => k.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|");
  const sorot = (t) => t.split(new RegExp(`(${pola})`, "gi")).map((x, i) => (i % 2 ? h("mark", {}, x) : x));
  const tujuan = (x) => (x.jenis === "aset" ? rute("aset", { kata: x.judul }) : x.jenis === "tugas" ? rute("progres", { tugas: x.judul }) : x.berkas.startsWith("peluncuran/") ? rute("peluncuran") : rute("dokumen", { berkas: x.berkas }));
  return [kepala(`Hasil untuk "${kata}"`, hasil.length ? `${hasil.length} ditemukan di dokumen, aset, dan tugas.` : ""),
    hasil.length ? h("ul.temu", {}, hasil.map((x) => h("li", {}, h("a", { href: tujuan(x) }, h("span", {}, cap(besarAwal(x.jenis)), " ", h("strong", {}, sorot(x.judul))), x.cuplikan && h("span.redup", {}, sorot(x.cuplikan))))))
      : sunyi("Tidak ada yang cocok. Coba kata yang lebih pendek.")];
}

// ---------- samping, rute, dan pembaruan sendiri ----------

function samping(halaman) {
  const lama = $("#cari"), fokus = document.activeElement === lama, tema = document.documentElement.dataset.tema;
  const kotakCari = proyek && (lama ?? h("input", { type: "search", id: "cari", placeholder: "Cari di game ini", "aria-label": "Cari di semua dokumen, aset, dan tugas", oninput: jedaCari }));
  $("#samping").replaceChildren(...[
    h("a.semua", { href: "#/" }, "Semua game"),
    proyek && h("div", {}, h(".judul", {}, proyek.nama), proyek.baca_saja && h("p.kecil.redup", {}, "Baca saja")),
    kotakCari,
    proyek && h("nav", { "aria-label": "Halaman" }, HALAMAN.map(([k, n]) => h("a", { href: `#/${proyek.id}/${k}`, "aria-current": k === halaman && "page" }, n))),
    h(".kaki", {},
      h("button.polos", { type: "button", onclick: () => {
        const gelap = tema ? tema === "gelap" : matchMedia("(prefers-color-scheme: dark)").matches;
        document.documentElement.dataset.tema = gelap ? "terang" : "gelap";
        try { localStorage.setItem("tema", gelap ? "terang" : "gelap"); } catch {}
        samping(halaman);
      } }, (tema ? tema === "gelap" : matchMedia("(prefers-color-scheme: dark)").matches) ? "Mode terang" : "Mode gelap"),
      h("button.polos", { type: "button", onclick: tanyaMatikan }, "Matikan dashboard")),
  ].filter(Boolean));
  if (fokus) kotakCari?.focus();
}

let jeda;
function jedaCari(e) {
  clearTimeout(jeda);
  const kata = e.target.value.trim();
  jeda = setTimeout(() => (kata ? location.replace(rute("cari", { kata })) : location.replace(rute("ringkasan"))), 250);
}

function tanyaMatikan() {
  kotak.replaceChildren(h("div", {}, h("h2", {}, "Matikan dashboard?"), h("p", {}, "Agent dan berkas game tidak terpengaruh. Buka lagi dengan klik dua kali pintasan Buka Dashboard, atau ", h("code", {}, "/roblox-autopilot-horor:dashboard"), "."),
    h(".deret", {}, h("button.utama", { type: "button", onclick: async () => {
      try { await kirim("/api/matikan", {}); } catch (e) { return pesan(e.message); }
      putus = true;
      kotak.close();
      isi.replaceChildren(kepala("Dashboard sudah mati", "Halaman ini hidup lagi sendiri setelah dashboard dibuka."));
    } }, "Matikan"), h("button", { type: "button", onclick: () => kotak.close() }, "Batal"))));
  kotak.showModal();
}

function baca() {
  const [jalur, q] = location.hash.slice(1).split("?");
  const [, id, halaman] = jalur.split("/").map(decodeURIComponent);
  return { id, halaman: halaman || "ringkasan", q: new URLSearchParams(q) };
}

/** Gambar halaman sekarang. `diam`: dipanggil oleh pembaruan sendiri, jadi posisi dan yang terbuka dipertahankan. */
async function muat(diam = false) {
  // Pembaruan yang mendahului pemuatan pertama harus menggambar semuanya, termasuk menu samping.
  baru ||= !diam;
  diam = !baru;
  const { id, halaman, q } = baca(), nomor = ++nomorMuat;
  let anak, d, tab;
  try {
    if (!id) {
      d = await ambil("/api/proyek");
      if (nomor !== nomorMuat) return;
      proyek = null;
      anak = () => halamanSemua(d);
      tab = "Semua game";
    } else {
      const cari = halaman === "cari", nama = HALAMAN.find(([k]) => k === halaman)?.[1];
      if (!cari && !nama) throw Object.assign(new Error("Halaman ini tidak ada."), { dariServer: true });
      if (!TAHAP.length) TAHAP = (await ambil("/api/proyek")).tahap;
      d = await ambil(`/api/${encodeURIComponent(id)}/${cari ? "ringkasan" : halaman}`);
      if (nomor !== nomorMuat) return;
      if (cari) d.tambahan = (await ambil(`/api/${id}/cari?${new URLSearchParams({ kata: q.get("kata") ?? "" })}`)).hasil;
      const pilih = halaman === "dokumen" && dokumenDipilih(d.data, q);
      if (pilih) d.tambahan = await ambil(`/api/${id}/isi?${new URLSearchParams({ berkas: pilih })}`).catch((e) => { if (!e.dariServer) throw e; return { galat: e.message }; });
      if (nomor !== nomorMuat) return;
      proyek = d.proyek;
      anak = () => (cari ? halamanCari(q.get("kata") ?? "", d.tambahan) : GAMBAR[halaman](d.data, q, d.tambahan));
      tab = `${cari ? "Cari" : nama}, ${proyek.nama}`;
    }
    const cetak = JSON.stringify(d);
    if (diam && cetak === terakhir) return;
    anak = anak();
    terakhir = cetak;
  } catch (e) {
    if (nomor !== nomorMuat) return;
    if (!e.dariServer) return tandaPutus(e);
    anak = [kepala("Tidak bisa ditampilkan", e.message), h("p", {}, h("a", { href: "#/" }, "Lihat semua game"))];
    tab = "Tidak bisa ditampilkan";
    terakhir = "";
  }
  const buka = new Map([...isi.querySelectorAll("details[data-kunci]")].map((x) => [x.dataset.kunci, x.open]));
  const aktif = document.activeElement?.dataset?.kunci, letak = aktif && document.activeElement.selectionStart, y = scrollY;
  document.title = tab;
  baru = false;
  if (!diam) samping(halaman);
  isi.replaceChildren(...[anak].flat(4).filter(Boolean));
  if (diam) {
    for (const x of isi.querySelectorAll("details[data-kunci]")) if (buka.has(x.dataset.kunci)) x.open = buka.get(x.dataset.kunci);
    const f = aktif && isi.querySelector(`[data-kunci="${CSS.escape(aktif)}"]`);
    if (f) { f.focus({ preventScroll: true }); if (letak !== undefined && f.setSelectionRange) f.setSelectionRange(letak, letak); }
    scrollTo(0, y);
  } else {
    scrollTo(0, 0);
    const t = q.get("tugas") && [...isi.querySelectorAll(".tugas")].find((x) => x.textContent.replace(/\s+/g, " ").includes(q.get("tugas").slice(0, 60)));
    if (t) { t.open = true; t.scrollIntoView({ block: "center" }); }
  }
}

function tandaPutus(e) {
  console.warn(e);
  putus = true;
  const k = $("#kabar");
  k.hidden = false;
  k.textContent = "Dashboard sedang mati, jadi isinya mungkin sudah lama. Buka lagi lewat pintasan Buka Dashboard.";
}

/** Tanya server apakah ada berkas yang berubah. Tidak memakai token, karena hanya membaca berkas di komputer ini. */
async function periksa() {
  const { id } = baca();
  try {
    const d = await ambil(id ? `/api/${encodeURIComponent(id)}/sidik` : "/api/sidik");
    if (putus) return location.reload();
    const kunci = `${id ?? ""}:${d.sidik}`;
    if (sidik !== kunci) tertunda = true;
    sidik = kunci;
    // Musik atau video yang sedang diputar di halaman tidak dipotong. Perubahannya digambar sesudahnya.
    if (tertunda && ![...isi.querySelectorAll("audio, video")].some((m) => !m.paused)) { tertunda = false; await muat(true); }
  } catch (e) {
    if (!e.dariServer) tandaPutus(e);
  }
}
(async function ulang() {
  if (!document.hidden) await periksa();
  setTimeout(ulang, 2000);
})();
document.addEventListener("visibilitychange", () => document.hidden || periksa());

addEventListener("hashchange", () => { if (penampil.open) penampil.close(); sidik = ""; muat(); });
muat();
