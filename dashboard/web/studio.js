import {
  h,
  $,
  rute,
  waktu,
  baca,
  pesan,
  proyek,
  kotak,
  kirim,
  muat,
  kepala,
  cap,
  bagian,
  sunyi,
  tombolCatatan,
  md,
  urlBerkas,
  bingkai,
  tampilkan,
  tabelData,
  kartuTugas,
  tangga,
  TAHAP,
  namaTahap,
  tanggalTahap,
  jedaCari,
  tanyaMatikan,
  ukuran,
  salin,
  galeriBerkas,
  tanggal,
  batang,
} from "./app.js";
import { voices, cinema } from "./suara.js";

export const pages = [
  ["ringkasan", "Ringkasan", "grid", "Studio"],
  ["agen", "Tim agent", "team"],
  ["progres", "Produksi", "board"],
  ["persetujuan", "Persetujuan", "check"],
  ["notifikasi", "Aktivitas", "bell"],
  ["rancangan", "Arah kreatif", "spark", "Kreatif"],
  ["bab", "Bab & dunia", "map"],
  ["aset", "Pustaka aset", "cube"],
  ["suara", "Studio suara", "wave"],
  ["sinema", "Audio & sinema", "film"],
  ["hasil", "Rekaman game", "image"],
  ["kualitas", "Kualitas & QA", "shield", "Validasi"],
  ["pemain", "Pengalaman pemain", "heart"],
  ["sistem", "Sistem & MCP", "cpu"],
  ["biaya", "Token & biaya", "chart"],
  ["dokumen", "Dokumen", "file", "Proyek"],
  ["riwayat", "Git & pemulihan", "git"],
  ["peluncuran", "Peluncuran", "launch"],
  ["setelah-rilis", "Setelah rilis", "pulse"],
];
const paths = {
  grid: "M3 3h7v7H3z M14 3h7v7h-7z M3 14h7v7H3z M14 14h7v7h-7z",
  team: "M15 21v-2a6 5 0 0 0-12 0v2 M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0 M17 4q6 3 0 7 M18 15q4 1 3 6",
  board: "M3 4h18v16H3z M8 8v8 M12 8v4 M16 8v6",
  check: "M21 12a9 9 0 1 1-6-8.5 M8 11l4 4 9-10",
  spark: "M10 4q1.5 8 9 9-7.5 1-9 9-1-8-9-9 8-1 9-9 M19 2v6 M16 5h6",
  map: "M3 5l6-2 6 2 6-2v16l-6 2-6-2-6 2z M9 3v16 M15 5v16",
  cube: "M12 2l9 5v10l-9 5-9-5V7z M3 7l9 5 9-5 M12 12v10 M8 5l9 5",
  wave: "M2 10v4 M6 6v12 M10 2v20 M14 8v8 M18 5v14 M22 10v4",
  film: "M3 4h18v16H3z M3 8h18 M3 16h18 M7 4v4m5-4v4m5-4v4 M7 16v4m5-4v4m5-4v4",
  image: "M3 4h18v16H3z M3 16l5-5 5 5 4-4 4 4 M16 8a1 1 0 1 0 2 0 1 1 0 1 0-2 0",
  shield: "M12 2l9 4v5q-1 7-9 11-8-4-9-11V6z M8 12l3 3 5-6",
  heart: "M12 21L3 12Q-2 1 8 4L12 7 16 4Q26 1 21 12z",
  cpu: "M5 5h14v14H5z M9 9h6v6H9z M9 2v3m6-3v3 M9 19v3m6-3v3 M2 9h3m-3 6h3 M19 9h3m-3 6h3",
  chart: "M4 20V9m5 11V4m6 16V12m5 8V6",
  file: "M5 2h9l5 5v15H5z M14 2v6h5 M9 12h6m-6 4h4",
  git: "M8 5a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0 M8 19a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0 M5.5 8v8 M21 7a3 3 0 1 1-6 0 3 3 0 1 1 6 0 M18 10q0 8-10 9",
  launch: "M8 15l-3-1-3 1 4-6 4-1Q14 2 22 2q0 8-6 12l-1 4-6 4 1-4z M5 18l-3 4 M15 8a1 1 0 1 0 2 0 1 1 0 1 0-2 0",
  pulse: "M2 12h5l3-9 4 18 3-9h5",
  bell: "M5 16c3-3-2-12 7-12s4 9 7 12v1H5z M10 21h4 M12 2v2",
  down: "M6 9l6 6 6-6",
  next: "M9 6l6 6-6 6",
  arrow: "M4 12h16m-6-6 6 6-6 6",
  search: "M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0 M15 15l6 6",
  menu: "M3 5h18M3 12h18M3 19h18",
  panel: "M3 4h18v16H3z M9 4v16",
  sun: "M17 12a5 5 0 1 0-10 0 5 5 0 0 0 10 0 M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1",
  moon: "M20 15A9 9 0 0 1 9 3 9.5 9.5 0 1 0 20 15",
  warning: "M12 3L2 20h20z M12 9v5m0 3v.1",
  time: "M21 12a9 9 0 1 0-18 0 9 9 0 0 0 18 0 M12 7v5l4 2",
  refresh: "M19 9a8 8 0 1 0 0 7 M19 3v6h-6",
  note: "M20 14V4H4v16h10z M14 20v-6h6M8 9h8",
  close: "M5 5l14 14M5 19L19 5",
  power: "M12 2v10 M7 5a9 9 0 1 0 10 0",
};
export function icon(name) {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("aria-hidden", "true");
  const path = document.createElementNS(svg.namespaceURI, "path");
  path.setAttribute("d", paths[name]);
  svg.append(path);
  return svg;
}
export const num = (n) => (n == null ? "—" : n.toLocaleString("id-ID", { maximumFractionDigits: 2 }));
const small = (text) => h("span.redup.kecil", {}, text);
const heading = (title, page, text = "Lihat semua") =>
  h(".kepala", {}, h("h2", {}, title), page && h("a.link", { href: rute(page) }, text, icon("arrow")));
const button = (name, label, click, cls = "") =>
  h("button.icon" + cls, { type: "button", title: label, "aria-label": label, onclick: click }, icon(name));
export const chip = (name, tint = "violet") => h(".glyph." + tint, {}, icon(name));
const entry = (name, title, text, page, tint) =>
  h(
    page ? "a.entry" : "div.entry",
    { href: page && rute(page) },
    chip(name, tint),
    h(".copy", {}, h("strong", {}, title), small(text)),
    page && icon("next"),
  );
const fact = (label, amount, detail, name, page, tint) =>
  h(
    page ? "a.fact" : "div.fact",
    { href: page && rute(page) },
    h(".deret", {}, chip(name, tint), h("span", {}, label)),
    h("strong", {}, amount),
    small(detail),
  );
export const select = (label, items, value, change) =>
  h(
    "label.filter",
    {},
    label,
    h(
      "select",
      { onchange: (e) => change(e.target.value) },
      items.map(([v, n]) => h("option", { value: v, selected: v === value }, n)),
    ),
  );
export const empty = (title, text) => h(".empty", {}, icon("file"), h("strong", {}, title), small(text));
const projectKey = (k) => "studio." + proyek.id + "." + k;
function store(k, v) {
  try {
    localStorage.setItem(k, JSON.stringify(v));
  } catch {}
}
function read(k, fallback) {
  try {
    return JSON.parse(localStorage.getItem(k)) ?? fallback;
  } catch {
    return fallback;
  }
}
const narrow = matchMedia("(max-width:860px)");
function drawer(open) {
  document.body.classList.toggle("menu-open", open);
  $("#badan").inert = open;
  $("#samping").inert = narrow.matches && !open;
  if (open) $("#samping button").focus();
  else if (narrow.matches) $("#menu")?.focus();
}
narrow.addEventListener("change", () => {
  $("#samping").inert = narrow.matches;
  if (document.body.classList.contains("menu-open")) drawer(false);
});
addEventListener("keydown", (e) => {
  if (e.key === "Escape" && document.body.classList.contains("menu-open")) drawer(false);
  if (e.key === "Tab" && document.body.classList.contains("menu-open")) {
    const elements = [...document.querySelectorAll("#samping a, #samping button")];
    if (e.shiftKey && document.activeElement === elements[0]) {
      e.preventDefault();
      elements.at(-1).focus();
    } else if (!e.shiftKey && document.activeElement === elements.at(-1)) {
      e.preventDefault();
      elements[0].focus();
    }
  }
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k" && $("#cari")) {
    e.preventDefault();
    $("#cari").focus();
  }
});
export function shell(page) {
  const old = $("#cari"),
    focus = old && document.activeElement === old;
  const root = document.documentElement;
  const light =
    root.dataset.tema === "terang" || (!root.dataset.tema && matchMedia("(prefers-color-scheme: light)").matches);
  const theme = light ? "gelap" : "terang";
  const collapse = () => {
    if (narrow.matches) return drawer(false);
    store("studio.collapse", document.body.classList.toggle("collapsed"));
  };
  document.body.classList.toggle("collapsed", read("studio.collapse", false));
  $("#samping").replaceChildren(
    ...[
      h(
        ".logo",
        {},
        h("img", { src: "/web/ikon.svg", alt: "" }),
        h("span", {}, "Autopilot", h("b", {}, "Studio")),
        button("panel", "Ciutkan atau buka menu", collapse),
      ),
      h(
        "a.semua",
        { href: "#/", "aria-label": proyek?.nama ? proyek.nama + " · Semua game" : "Semua game", title: "Semua game" },
        icon("cube"),
        h("span", {}, proyek?.nama || "Semua game"),
        icon("down"),
      ),
      proyek &&
        h(
          "nav",
          { "aria-label": "Halaman" },
          pages.map(([k, n, i, group]) => [
            group && h("div.group", {}, group),
            h(
              "a",
              {
                href: rute(k),
                "aria-label": n,
                title: n,
                "aria-current": page === k && "page",
                onclick: () => drawer(false),
              },
              icon(i),
              h("span", {}, n),
            ),
          ]),
        ),
      h(
        ".kaki",
        {},
        h(
          "button.polos",
          { title: "Matikan dashboard", onclick: tanyaMatikan },
          icon("power"),
          h("span", {}, "Matikan dashboard"),
        ),
      ),
    ].filter(Boolean),
  );
  const search =
    proyek &&
    (old ??
      h("input", {
        type: "search",
        id: "cari",
        placeholder: "Cari…",
        "aria-label": "Cari di semua dokumen, aset, dan tugas",
        oninput: jedaCari,
      }));
  if (search && !focus) search.value = baca().q.get("kata") || "";
  $("#top").replaceChildren(
    ...[
      button("menu", "Buka navigasi", () => drawer(true), ".mobile"),
      h(".crumb", {}, "Studio", icon("next"), h("strong", {}, proyek?.nama || "Semua game")),
      search && h(".search", {}, icon("search"), search, h("kbd", {}, "Ctrl K")),
      proyek?.demo && h("span.demoLabel", {}, "Demo"),
      h(".spacer"),
      h("span", { id: "sync", class: "sync", title: "Pemeriksaan data terakhir" }, "Lokal"),
      button(light ? "moon" : "sun", "Mode " + theme, () => {
        root.dataset.tema = theme;
        try {
          localStorage.setItem("tema", theme);
        } catch {}
        shell(page);
      }),
      proyek &&
        h("a.icon", { href: rute("notifikasi"), title: "Aktivitas", "aria-label": "Aktivitas" }, icon("bell")),
      h("span.avatar", { title: proyek?.baca_saja ? "Baca saja" : "Owner lokal" }, proyek?.baca_saja ? "R" : "O"),
    ].filter(Boolean),
  );
  $("#top .mobile").id = "menu";
  $("#veil").onclick = () => drawer(false);
  if (document.body.classList.contains("menu-open")) drawer(false);
  $("#samping").inert = narrow.matches;
  if (focus) search.focus();
  synced();
}
export function synced() {
  if ($("#sync"))
    $("#sync").textContent =
      "Lokal · " + new Date().toLocaleTimeString("id-ID", { hour: "2-digit", minute: "2-digit" });
}

function notices(d) {
  const all = [];
  function add(group, title, detail, page, name, tint) {
    all.push({
      group,
      title,
      detail,
      page,
      name,
      tint,
      key: [group, title, detail]
        .join("|")
        .split("")
        .reduce((v, x) => (Math.imul(31, v) + x.charCodeAt(0)) | 0, 0),
    });
  }
  const s = d.status,
    u = d.pemakaian;
  if (s.tahap === "siap publik")
    add(
      "Tahap",
      "Tahap siap publik tercatat",
      "Periksa semua gerbang sebelum rilis",
      "peluncuran",
      "launch",
      "blue",
    );
  s.menunggu.forEach((a) =>
    add("Owner", a.teks, a.jawab || "Periksa usulan director", "persetujuan", "check", "gold"),
  );
  if (d.handoff?.platform !== "codex" && d.aktivitas.menunggu)
    add("Owner", d.aktivitas.menunggu.pesan, "Claude menunggu jawaban", "agen", "team", "gold");
  d.terhambat.forEach((t) =>
    add("Produksi", t.nomor + " · " + t.nama, t.hambatan || "Tugas terhambat", "progres", "warning", "red"),
  );
  if (s.hambatan && !d.terhambat.length) add("Produksi", "Hambatan", s.hambatan, "progres", "warning", "red");
  d.findings.forEach((t) =>
    add("QA", t.teks, t.berat + " · " + t.status, "kualitas", "shield", t.berat === "Berat" ? "red" : "gold"),
  );
  d.failed.forEach((t) => add("QA", t, "Periksa hasil pengujian", "kualitas", "file", "red"));
  if (d.control.paused) add("Produksi", "Dispatch dijeda", "Klaim baru ditahan", "agen", "time", "gold");
  if (u?.monthly_idr && Math.max(u.reported_spend_idr, u.estimated_api_idr) >= 0.8 * u.monthly_idr)
    add(
      "Biaya",
      "Anggaran mencapai 80% atau lebih",
      "Periksa angka terlapor dan perkiraan",
      "biaya",
      "chart",
      "gold",
    );
  if (u?.monthly_tokens && u.observed_tokens >= 0.8 * u.monthly_tokens)
    add("Biaya", "Pemakaian token mendekati batas proyek", u.platform, "biaya", "chart", "gold");
  if (d.low) add("Sistem", "RAM bebas di bawah 2 GiB", "Kapasitas produksi dibatasi", "sistem", "cpu", "gold");
  for (const t of s.riwayat_tahap?.baris ?? [])
    add("Tahap", t[0], t.slice(1).join(" · "), "progres", "check", "green");
  for (const t of d.control.log ?? [])
    add("Keputusan", actions[t[1]] || t[1], t[2] + " · " + tanggal(t[0]), "persetujuan", "note", "blue");
  if (d.aktivitas.commit) add("Git", d.aktivitas.commit.pesan, d.aktivitas.commit.kode, "riwayat", "git", "blue");
  return all;
}
export function overview(d) {
  const s = d.status,
    p = d.progres,
    u = d.pemakaian,
    o = d.handoff,
    issues = notices(d).filter((a) => !["Git", "Keputusan", "Tahap"].includes(a.group));
  const name = o?.platform === "codex" ? "Codex" : o?.platform === "claude" ? "Claude Code" : "Belum terikat";
  const teams = new Set(d.dikerjakan.map((x) => x.pemilik).filter(Boolean));

  return [
    kepala(
      "Ringkasan studio",
      null,
      tombolCatatan("umum", "Catatan"),
      button("refresh", "Perbarui data", () => muat()),
    ),
    h(
      ".heroRow",
      {},
      h(
        "section.hero" + (d.hero ? "" : ".abstract"),
        {},
        d.hero && h("img", { src: urlBerkas(d.hero), alt: "", fetchPriority: "high" }),
        h(
          ".heroCopy",
          {},
          h(".eyebrow", {}, h("i.dot"), "PROYEK  /  " + name),
          h("h2", {}, s.judul),
          h(
            "p",
            {},
            [s.rating?.split(",")[0], s.bab && "Bab " + s.bab, namaTahap(s.tahap)].filter(Boolean).join("   ·   "),
          ),
          h(
            ".deret",
            {},
            h("a.primary", { href: rute("progres") }, "Buka produksi", icon("arrow")),
            d.hero && button("image", "Lihat sampul", () => tampilkan(d.hero)),
          ),
        ),
      ),
      h(
        "section.attention",
        {},
        heading("Perlu perhatian", "notifikasi", "Semua"),
        issues.length
          ? issues.slice(0, 3).map((x) => entry(x.name, x.title, x.detail, x.page, x.tint))
          : empty("Tidak ada antrean", "Belum ada permintaan atau kendala tercatat."),
      ),
    ),
    h(
      ".facts",
      {},
      fact(
        "Tugas terbukti",
        p.persen == null ? "—" : p.persen + "%",
        p.terbukti + " dari " + p.total + " tugas terjadwal",
        "board",
        "progres",
        "violet",
      ),
      fact(
        "Peran ditugaskan",
        teams.size || "—",
        d.dikerjakan.length + " tugas dalam proses",
        "team",
        "agen",
        "blue",
      ),
      fact("Dialog sinema", num(d.lines), d.reviews + " take disetujui di registri", "wave", "suara", "green"),
      fact(
        "Token " + (u?.platform || "tercatat"),
        num(u?.observed_tokens),
        u?.utc_month ? u.utc_month + " UTC · termasuk cache" : "Pemakaian belum tersedia",
        "chart",
        "biaya",
        "gold",
      ),
    ),
    s.peringatan.map((p) => h("p.peringatan", {}, p)),
    h(
      ".studioPair",
      {},
      h(
        "section",
        {},
        heading("Jalur produksi", "progres", "Papan tugas"),
        s.tahap_ke !== null && tangga(TAHAP, s.tahap_ke, tanggalTahap(s.riwayat_tahap)),
        s.langkah && entry("pulse", "Langkah terakhir", s.langkah, null, "green"),
        s.berikutnya && entry("arrow", "Berikutnya", s.berikutnya, "progres", "violet"),
      ),
      h(
        "section",
        {},
        heading("Pekerjaan tim", "agen"),
        d.dikerjakan.length
          ? d.dikerjakan
              .slice(0, 4)
              .map((t) =>
                entry("team", t.nomor + "  " + t.nama, t.pemilik || "Pemilik belum tercatat", "agen", "blue"),
              )
          : sunyi(s.sedang || "Tidak ada tugas aktif."),
        o?.checkpoint &&
          entry(
            "git",
            "Checkpoint " + o.checkpoint.head.slice(0, 8),
            tanggal(o.checkpoint.time),
            "riwayat",
            "green",
          ),
      ),
    ),
    h(
      ".studioPair",
      {},
      h(
        "section",
        {},
        heading("Bukti visual", "hasil"),
        d.screens.length ? galeriBerkas(d.screens) : sunyi("Belum ada gambar di folder bukti."),
      ),
      h(
        "section",
        {},
        heading("Aktivitas terakhir", "notifikasi"),
        d.aktivitas.commit && entry("git", d.aktivitas.commit.pesan, tanggal(d.aktivitas.commit.waktu), "riwayat"),
        s.hasil && md(s.hasil),
        s.belum_diuji && entry("shield", "Belum diuji", s.belum_diuji, "kualitas", "gold"),
      ),
    ),
  ];
}
const actions = {
  accept: "Setujui arah kreatif",
  decline: "Tolak usulan",
  revise: "Minta revisi",
  pause: "Jeda tugas baru",
  resume: "Lanjutkan penugasan",
  priority: "Atur prioritas",
};
function control(d, action, target = "", version = "") {
  if (proyek.baca_saja) return null;
  const label = actions[action];
  return h(
    "button" + (action === "accept" || action === "resume" ? ".utama" : ""),
    {
      onclick: () => {
        const currentProject = proyek.id;
        const pass = h("input", {
          required: true,
          type: "password",
          autocomplete: "off",
          maxLength: 80,
          id: "kode",
        });
        const err = h("p", { role: "alert" });
        const ok = h("button.utama", { type: "submit" }, "Konfirmasi");
        kotak.replaceChildren(
          h(
            "form",
            {
              onsubmit: async (e) => {
                e.preventDefault();
                ok.disabled = true;
                try {
                  await kirim(
                    "/api/" + currentProject + "/kendali",
                    { action, target, version, revision: d.control.revision || 0 },
                    { "X-Owner": pass.value },
                  );
                  kotak.close();
                  pesan("Keputusan tersimpan");
                  await muat();
                } catch (e) {
                  err.textContent = e.message;
                } finally {
                  ok.disabled = false;
                  pass.value = "";
                }
              },
            },
            h("h2", {}, label + " " + target),
            h(
              "p",
              {},
              action === "priority"
                ? target
                  ? "Tugas didahulukan jika semua syarat terpenuhi."
                  : "Hapus prioritas."
                : action === "pause"
                  ? "Tahan klaim baru. Tugas berjalan tidak dihentikan."
                  : action === "resume"
                    ? "Buka kembali klaim sesuai batas biaya dan mutu."
                    : "Simpan keputusan untuk usulan ini. Director harus mencocokkan bukti dan mencatatnya. Izin belanja, unggah, penghapusan, rating dan rilis tetap terpisah.",
            ),
            h("label", { for: "kode" }, "Kode kendali lokal · berlaku 15 menit"),
            pass,
            small("Dari terminal owner di folder game"),
            h("code", {}, 'python "$Plugin\\dashboard\\dashboard.py" izin .'),
            err,
            h(".deret", {}, ok, h("button", { type: "button", onclick: () => kotak.close() }, "Batal")),
          ),
        );
        kotak.showModal();
        pass.focus();
      },
    },
    label,
  );
}

function agents(d) {
  const c = d.control,
    queue = h(".queue"),
    tasks = d.tasks;
  let filter = "all",
    order = "status";
  function draw() {
    const rows = tasks.filter((t) => filter === "all" || t.kolom === filter);
    const groups = ["dikerjakan", "terhambat", "menunggu", "selesai"];
    rows.sort((a, b) =>
      order === "status"
        ? groups.indexOf(a.kolom) - groups.indexOf(b.kolom)
        : order === "agent"
          ? a.pemilik.localeCompare(b.pemilik)
          : a.nomor.localeCompare(b.nomor),
    );
    queue.replaceChildren(
      ...(rows.length
        ? rows.map((t) => {
            const claim = c.claims?.[t.nomor],
              review = t.next?.step || "";
            const age = claim ? Math.max(0, Math.floor((Date.now() - Date.parse(claim.since)) / 60000)) : null;
            return h(
              "section.agent",
              {},
              h(
                ".kepala",
                {},
                h(
                  ".deret",
                  {},
                  chip("team", t.kolom === "terhambat" ? "red" : "blue"),
                  h(
                    "div",
                    {},
                    h("strong", {}, t.pemilik || "Belum ditugaskan"),
                    h(
                      "p.redup.kecil",
                      {},
                      t.pemeriksa ? "Pemeriksa · " + t.pemeriksa : "Pemeriksa belum tercatat",
                    ),
                  ),
                ),
                cap(t.kolom, t.kolom === "selesai" ? "beres" : t.kolom === "terhambat" ? "bahaya" : ""),
              ),
              kartuTugas(t),
              h(
                ".deret",
                {},
                small(
                  [
                    claim && "Klaim " + claim.step + " · " + tanggal(claim.since) + " · " + num(age) + " mnt lalu",
                    t.setelah && "Setelah " + t.setelah,
                    t.akses && "Akses " + t.akses,
                    t.kolom === "dikerjakan" && review && "Langkah " + review,
                    t.reports?.length && t.reports.length + " laporan",
                    c.priority === t.nomor && "Prioritas",
                  ]
                    .filter(Boolean)
                    .join("   ·   "),
                ),
              ),
              h(
                ".deret",
                {},
                t.kolom === "menunggu" && t.nomor && !t.nanti && control(d, "priority", t.nomor, d.version),
                tombolCatatan("Minta status atau pemeriksaan independen " + t.nomor, "Minta tinjauan"),
                t.reports?.map((f) => h("a", { href: rute("dokumen", { berkas: f }) }, f.split("/").pop())),
              ),
            );
          })
        : [empty("Tidak ada tugas", "Periksa BACKLOG.md atau ubah filter.")]),
    );
  }
  draw();
  return [
    kepala(
      "Tim agent",
      "Klaim mencatat waktu penugasan. Aktivitas proses dan durasi eksekusi tidak terpantau.",
      button("refresh", "Periksa status", () => muat()),
      control(d, c.paused ? "resume" : "pause"),
    ),
    h(
      ".facts",
      {},
      fact(
        "Platform",
        d.owner?.platform || "—",
        d.owner?.bound ? "Sesi terikat" : "Belum terikat",
        "cpu",
        "sistem",
        "blue",
      ),
      fact("Penugasan", c.paused ? "Dijeda" : "Normal", "Tetap mengikuti gerbang", "board", "progres", "violet"),
      fact("Prioritas", c.priority || "—", "Antrean berikutnya", "arrow", "progres", "gold"),
      fact(
        "Checkpoint",
        d.owner?.checkpoint.head.slice(0, 7) || "—",
        d.owner ? tanggal(d.owner.checkpoint.time) : "Belum tercatat",
        "git",
        "riwayat",
        "green",
      ),
    ),
    h(
      ".deret",
      {},
      select(
        "Tugas",
        [["all", "Semua"], ...["menunggu", "dikerjakan", "terhambat", "selesai"].map((k) => [k, k])],
        "all",
        (x) => {
          filter = x;
          draw();
        },
      ),
      select(
        "Urutan",
        [
          ["status", "Status"],
          ["agent", "Agent"],
          ["id", "Nomor"],
        ],
        "status",
        (x) => {
          order = x;
          draw();
        },
      ),
      c.priority && control(d, "priority", "", d.version),
      h("a.link", { href: rute("biaya") }, "Model dan pemakaian", icon("arrow")),
    ),
    queue,
  ];
}

function approvals(d) {
  const s = d.status,
    log = d.control.log || [],
    creative = ["B", "C"].includes(s.tahap) && s.menunggu.length;
  const previous = log.find((row) => row[3] === d.version);
  return [
    kepala("Persetujuan", "Konfirmasi berisiko tinggi tetap melalui sesi owner."),
    h(
      "section",
      {},
      heading("Menunggu keputusan", "rancangan", "Periksa bukti"),
      s.menunggu.length
        ? s.menunggu.map((m) =>
            h(
              ".request",
              {},
              md(m.teks),
              m.jawab && h("button", { onclick: () => salin(m.jawab) }, "Salin jawaban untuk sesi aktif"),
            ),
          )
        : sunyi("Belum ada permintaan tertulis."),
      !!creative &&
        h(
          "p",
          {},
          "Keputusan mengarahkan tahap " +
            s.tahap +
            " berdasarkan versi rancangan saat ini. Jika risiko, biaya atau alternatif belum jelas, minta revisi. Konfirmasi pilihan khusus di sesi director.",
        ),
      previous
        ? cap(actions[previous[1]])
        : !!creative &&
            h(".deret", {}, ...["accept", "revise", "decline"].map((a) => control(d, a, s.tahap, d.version))),
      tombolCatatan("Usulan tahap " + s.tahap, "Beri masukan"),
    ),
    bagian(
      "Gerbang utama",
      s.persetujuan.map((t) =>
        entry(t.sudah ? "check" : "time", t.nama, t.nilai, "rancangan", t.sudah ? "green" : "gold"),
      ),
    ),
    bagian(
      "Riwayat kendali",
      log.length
        ? log.map(([t, a, k]) => entry("time", actions[a] + "  " + k, tanggal(t)))
        : sunyi("Belum ada tindakan di dashboard."),
    ),
  ];
}
function notifications(d) {
  const list = notices(d),
    box = h(".queue"),
    key = projectKey("read");
  const seen = new Set(read(key, []));
  let group = "all";
  function draw() {
    const rows = list.filter((x) => group === "all" || (group === "new" ? !seen.has(x.key) : group === x.group));
    box.replaceChildren(
      ...(rows.length
        ? rows.map((x) =>
            h(
              "section.notice",
              {},
              entry(x.name, x.title, x.detail, x.page, x.tint),
              h(
                "button",
                {
                  onclick: () => {
                    if (seen.has(x.key)) seen.delete(x.key);
                    else seen.add(x.key);
                    store(key, [...seen].slice(-300));
                    draw();
                  },
                },
                seen.has(x.key) ? "Sudah dibaca" : "Tandai dibaca",
              ),
            ),
          )
        : [empty("Tidak ada pemberitahuan", "Periksa lagi setelah pembaruan proyek.")]),
    );
  }
  draw();
  return [
    kepala("Aktivitas", "Ringkasan dari status proyek, pemeriksaan terakhir dan keputusan lokal."),
    select(
      "Tampilkan",
      [["all", "Semua"], ["new", "Belum dibaca"], ...[...new Set(list.map((x) => x.group))].map((g) => [g, g])],
      group,
      (x) => {
        group = x;
        draw();
      },
    ),
    box,
  ];
}

function chapters(d, q) {
  const choose = d.chapters.find((x) => String(x.number) === q.get("bab")) || d.chapters[0];
  if (!choose)
    return [
      kepala("Bab & dunia"),
      empty("Belum ada bab tertulis", "Isi bagian ### Bab 1 di NARASI.md atau LEVEL.md."),
      creativeLinks(),
    ];
  const x = choose;
  if (localStorage.getItem("studio.hide") === "yes")
    return [
      kepala("Bab & dunia"),
      empty("Spoiler disembunyikan", "Tampilkan detail di Arah kreatif untuk melihat narasi dan bukti."),
      h("a", { href: rute("rancangan") }, "Atur perlindungan cerita"),
    ];
  return [
    kepala("Bab & dunia", "Rencana kampanye dari dokumen produksi."),
    h(
      ".deret",
      {},
      d.chapters.map((t) =>
        h("a.tombol" + (t === x ? ".primary" : ""), { href: rute("bab", { bab: t.number }) }, "Bab " + t.number),
      ),
    ),
    h(
      "section",
      {},
      heading("Bab " + x.number + "  " + x.title, "suara", "Studio suara"),
      x.lines.length > 0 &&
        h(
          ".deret",
          {},
          x.lines.slice(0, 20).map((line) => h("a.tombol", { href: rute("suara", { line }) }, line)),
        ),
      x.pacing.length
        ? chart(
            x.pacing.map((r) => [r[0], ...r.slice(3, 5).map((n) => (/^[0-9]$/.test(n) ? Number(n) : null))]),
            ["Rencana", "Penguji"],
            9,
          )
        : sunyi("Kurva ketegangan belum dicatat di LEVEL.md."),
    ),
    h(
      ".studioPair",
      {},
      bagian(
        "Panduan bab",
        Object.entries(x.docs).map(([k, text]) =>
          h("details.lipat", { open: k === "NARASI" }, h("summary", {}, k), md(text)),
        ),
      ),
      bagian(
        "Pekerjaan terkait",
        x.tasks.length ? x.tasks.map(kartuTugas) : sunyi("Belum ada tugas berlabel bab ini."),
        x.media.length > 0 && galeriBerkas(x.media),
      ),
    ),
    creativeLinks(),
  ];
}
export function creativeLinks() {
  return h(
    "section",
    {},
    heading("Ruang director", "persetujuan", "Keputusan"),
    h(
      ".library",
      {},
      [
        ["HARAPAN", "Premis & harapan"],
        ["GDD", "Pilar permainan"],
        ["NARASI", "Tokoh & misteri"],
        ["ART", "Bahasa visual"],
        ["LEVEL", "Dunia & ritme"],
        ["KEPUTUSAN", "Keputusan"],
      ].map(([file, name]) =>
        h("a.tombol", { href: rute("dokumen", { berkas: "docs/studio/" + file + ".md" }) }, icon("file"), name),
      ),
    ),
    tombolCatatan("Arah kreatif"),
  );
}

function chart(rows, labels, max) {
  const height = max || Math.max(1, ...rows.flatMap((r) => r.slice(1)));
  const detail = h("p.redup", { role: "status" });
  function update(row) {
    detail.textContent = row[0] + "   ·   " + labels.map((l, i) => l + " " + num(row[i + 1])).join("  /  ");
  }
  update(rows.at(-1));
  return h(
    ".plot",
    {},
    h(
      ".deret",
      {},
      labels.map((l, i) => h(".key.c" + i, {}, l)),
    ),
    h(
      ".bars",
      {},
      rows.map((r) =>
        h(
          "button.bar",
          {
            title: r.join(" · "),
            "aria-label": r[0].slice(-5) + " · " + labels.map((l, i) => l + " " + num(r[i + 1])).join(", "),
            onclick: () => update(r),
            onfocus: () => update(r),
            onpointerenter: () => update(r),
          },
          ...labels.map((l, i) =>
            h("i.c" + i, {
              style: { height: r[i + 1] == null ? "0" : Math.max(1, (100 * r[i + 1]) / height) + "%" },
            }),
          ),
          h("span", {}, r[0].slice(-5)),
        ),
      ),
    ),
    detail,
  );
}
function players(d) {
  return [
    kepala("Pengalaman pemain", "Data manusia dari lembar uji. Skor otomatis dilaporkan di QA."),
    d.rounds.length
      ? d.rounds.map((g) => {
          const metrics = [...new Set(g.ratings.flatMap(Object.keys))];
          return bagian(
            "Putaran " + g.nomor + " · " + (g.putusan || "Belum dihitung"),
            small(g.ratings.length + " lembar berisi skor · " + g.versi),
            metrics.length
              ? chart(
                  g.ratings.map((v, i) => ["P" + (i + 1), ...metrics.map((m) => v[m] ?? null)]),
                  metrics,
                  9,
                )
              : sunyi("Belum ada penilaian."),
            metrics.length > 0 &&
              h(
                "p",
                {},
                "Rata-rata · " +
                  metrics
                    .map((k) => {
                      const v = g.ratings.map((x) => x[k]).filter(Number.isFinite);
                      return k + " " + num(v.reduce((a, b) => a + b, 0) / v.length) + " (n=" + v.length + ")";
                    })
                    .join("   /   "),
              ),
            g.isi && md(g.isi),
          );
        })
      : empty("Belum ada uji manusia", "Gerbang uji seram menunggu penguji yang memenuhi syarat."),
    bagian(
      "Penilaian pengalaman",
      d.other
        ? [
            small("Lembar manusia · skala 1–5"),
            tabelData(d.other),
            d.other.kepala.slice(1).map((label, i) => {
              const values = d.other.baris.map((row) => Number(row[i + 1])).filter(Number.isFinite);
              return (
                values.length > 0 &&
                small(
                  label +
                    " · " +
                    num(values.reduce((a, b) => a + b, 0) / values.length) +
                    " (n=" +
                    values.length +
                    ")",
                )
              );
            }),
          ]
        : sunyi("Belum ada tabel penilaian pengalaman di PLAYTEST.md."),
    ),
  ];
}

function costs(d) {
  const u = d.usage,
    box = h("section"),
    table = h("div");
  let period = "month",
    host = "all",
    range = "all";
  function draw() {
    const rows = {},
      data = d.history.filter(([h, m]) => (host === "all" || h === host) && (range === "all" || range === m));
    let unknown = 0;
    for (const [h, m, day, ...values] of data) {
      if (period !== "month" && !day) {
        unknown++;
        continue;
      }
      let label = m;
      if (period === "day") label = day;
      if (period === "week") {
        const date = new Date(day + "T00:00:00Z");
        date.setUTCDate(date.getUTCDate() - ((date.getUTCDay() + 6) % 7));
        label = date.toISOString().slice(0, 10);
      }
      const r = (rows[label] ??= [label, null, null]),
        i = h === "claude" ? 1 : 2;
      r[i] += values.reduce((a, b) => a + b, 0);
    }
    const visible = Object.keys(rows)
      .sort()
      .slice(-31)
      .map((k) => rows[k]);
    box.replaceChildren(
      heading("Token teramati · UTC"),
      visible.length ? chart(visible, ["Claude", "Codex"]) : sunyi("Tidak ada data pada rentang ini."),
      small("Maksimal 31 periode. Minggu dimulai Senin." + (unknown ? " Entri tanpa hari dikecualikan." : "")),
      h(
        "button",
        {
          disabled: !visible.length,
          onclick: () => {
            const a = h("a", {
              download: "tokens.csv",
              href: URL.createObjectURL(
                new Blob(["UTC,Claude,Codex\n" + visible.map((r) => r.join(",")).join("\n")], {
                  type: "text/csv",
                }),
              ),
            });
            a.click();
            setTimeout(() => URL.revokeObjectURL(a.href), 1000);
          },
        },
        "Ekspor grafik CSV",
      ),
    );
    table.replaceChildren(
      tabelData({
        kepala: ["Platform", "Agent", "Model", "Jalur", "Masuk", "Keluar", "Baca cache", "Tulis cache"],
        baris: (u?.groups || [])
          .filter((g) => host === "all" || g.platform === host)
          .map((g) => [
            g.platform,
            g.role,
            g.model,
            g.billing,
            ...[g.input_tokens, g.output_tokens, g.cache_read_input_tokens, g.cache_creation_input_tokens].map(
              num,
            ),
          ]),
      }),
    );
  }
  draw();
  const rp = (x) => (x == null ? "—" : "Rp" + num(x));
  return [
    kepala("Token & biaya", "Pemakaian yang teramati per host. Kuota penyedia tidak diketahui."),
    d.warning && sunyi(d.warning),
    h(
      ".facts",
      {},
      fact("Claude", num(u?.by_platform.claude), "token bulan ini", "chart", null, "gold"),
      fact("Codex", num(u?.by_platform.codex), "token bulan ini", "cpu", null, "green"),
      fact("API", rp(u?.estimated_api_idr), "estimasi tarif lokal", "pulse", null, "blue"),
      fact(
        "Pengeluaran",
        rp(u?.reported_spend_idr),
        u?.monthly_idr ? "Anggaran " + rp(u.monthly_idr) : "Anggaran belum diatur",
        "board",
        null,
        "violet",
      ),
    ),
    h(
      ".deret",
      {},
      select(
        "Periode",
        [
          ["month", "Bulanan"],
          ["week", "Mingguan"],
          ["day", "Harian"],
        ],
        period,
        (x) => {
          period = x;
          draw();
        },
      ),
      select(
        "Bulan",
        [["all", "Semua"], ...[...new Set(d.history.map((x) => x[1]))].map((x) => [x, x])],
        range,
        (x) => {
          range = x;
          draw();
        },
      ),
      select(
        "Platform",
        [
          ["all", "Semua"],
          ["claude", "Claude"],
          ["codex", "Codex"],
        ],
        host,
        (x) => {
          host = x;
          draw();
        },
      ),
    ),
    u?.monthly_idr > 0 &&
      u.reported_spend_idr != null &&
      bagian(
        "Anggaran terlapor",
        h(
          "p",
          {},
          num((100 * u.reported_spend_idr) / u.monthly_idr) +
            "% · " +
            rp(u.reported_spend_idr) +
            " dari " +
            rp(u.monthly_idr),
        ),
        h("progress", { max: u.monthly_idr, value: u.reported_spend_idr, "aria-label": "Pengeluaran terlapor" }),
      ),
    box,
    bagian(
      "Model & agent · bulan berjalan",
      table,
      small(
        "Cadangan per tugas · " +
          num(d.reserve) +
          " token / " +
          rp(d.reserve_idr) +
          " · batas token " +
          num(u?.monthly_tokens || null),
      ),
    ),
  ];
}

export function dependencies(tasks) {
  const edges = tasks.filter((t) => t.setelah && t.setelah !== "-");
  if (!edges.length) return null;
  const task = (k) => h("a.tombol", { href: rute("progres", { tugas: k }) }, k);
  return bagian(
    "Ketergantungan",
    edges.map((t) =>
      h(
        ".deret",
        {},
        t.setelah.split(",").map((k) => task(k.trim())),
        icon("arrow"),
        task(t.nomor),
        small(t.nama),
      ),
    ),
  );
}

function system(d) {
  const c = d.owner?.capabilities,
    s = d.sample;
  const names = [
    ...new Set([
      "python",
      "git",
      "git-lfs",
      "claude",
      "codex",
      "Roblox_Studio",
      "blender",
      "suara",
      "VoxCPM2",
      "Script Sync",
      ...d.integrations,
      ...d.paths,
      ...(c?.detected || []),
      ...(c?.unconfirmed || []),
      ...(c?.configured || []),
    ]),
  ];
  return [
    kepala(
      "Sistem & MCP",
      "Komputer server · " + tanggal(s.time) + " · sampel disimpan 10 detik",
      button("refresh", "Ambil sampel", () => muat()),
    ),
    h(
      ".facts",
      {},
      fact(
        "CPU",
        s.cpu == null ? "—" : num(s.cpu) + "%",
        s.cpu == null ? "Perlu dua sampel Windows" : "Antarsampel",
        "cpu",
        null,
        "violet",
      ),
      fact(
        "RAM bebas",
        s.free ? num(s.free / 1024) + " GiB" : "—",
        s.total ? num(s.total / 1024) + " GiB total" : "Tidak terukur",
        "pulse",
        null,
        "blue",
      ),
      fact("Disk bebas", num(d.disk[0] / 2 ** 30) + " GiB", "Volume proyek", "cube", null, "green"),
      fact("GPU", c?.gpu || "—", "Deteksi terakhir · doctor", "chart", null, "gold"),
    ),
    bagian(
      "Integrasi lokal",
      small(
        "Dashboard terhubung. Verifikasi MCP melalui perintah cek di sesi aktif. " +
          (c?.checked ? "Deteksi terakhir " + tanggal(c.checked) : "Belum ada waktu pemeriksaan."),
      ),
      h(
        ".tools",
        {},
        names.map((n) =>
          entry(
            "cpu",
            n,
            d.paths.includes(n)
              ? "Ada di PATH"
              : c?.configured?.includes(n)
                ? "Terdaftar · koneksi belum diuji"
                : c?.detected?.includes(n)
                  ? "Terdeteksi saat doctor"
                  : "Belum terverifikasi",
            null,
            "blue",
          ),
        ),
      ),
      c?.missing_voice?.length > 0 && small("Komponen suara belum ada · " + c.missing_voice.join(", ")),
    ),
    bagian(
      "Performa game · rekaman STATUS",
      d.performance?.baris?.length ? tabelData(d.performance) : sunyi("Belum ada pengukuran perangkat."),
    ),
  ];
}
export function gitPanel(d) {
  return bagian(
    "Ruang kerja Git",
    d.branch
      ? entry("git", d.branch, d.changed + " perubahan lokal", "progres", "blue")
      : sunyi("Status Git tidak tersedia."),
    d.files?.map((x) => h("code", {}, x)),
    d.owner &&
      entry(
        "time",
        "Checkpoint " + d.owner.checkpoint.head.slice(0, 8),
        tanggal(d.owner.checkpoint.time) +
          " · " +
          (d.owner.checkpoint.previous || "awal") +
          " → " +
          (d.owner.platform || "bebas"),
      ),
    small(
      "Sebelum memulihkan, hentikan penulis lama, periksa diff dan bukti, lalu gunakan studio.py inspect dari terminal. Pemulihan klaim hanya dari terminal owner.",
    ),
  );
}
export function releasePanel(d) {
  return bagian(
    "Pemeriksaan sebelum rilis",
    small("Identitas dari STATUS.md. Cocokkan kembali di Studio. Publikasi hanya oleh owner."),
    h(
      ".tools",
      {},
      entry("cube", "DEV", d.places[0] || "Belum tercatat"),
      entry("shield", "LIVE", d.places[1] || "Belum tercatat"),
      entry("pulse", "Uji seram", d.horror || "Belum ada hasil", "kualitas", "gold"),
      entry("warning", "QA", d.open + " temuan terbuka", "kualitas", d.open ? "red" : "blue"),
      entry("git", "Cadangan", num(d.backups) + " tercatat", "riwayat"),
      entry("check", "Persetujuan", d.approvals.filter((x) => x.sudah).length + " / 3 tercatat", "persetujuan"),
    ),
    batang(d.progress),
  );
}
export const screens = {
  agen: agents,
  persetujuan: approvals,
  notifikasi: notifications,
  bab: chapters,
  suara: voices,
  sinema: cinema,
  pemain: players,
  biaya: costs,
  sistem: system,
};
