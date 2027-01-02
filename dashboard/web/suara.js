import {
  h,
  pesan,
  proyek,
  kepala,
  cap,
  bagian,
  sunyi,
  tombolCatatan,
  kirim,
  bingkai,
  ukuran,
  rute,
  waktu,
  urlBerkas,
} from "./app.js";
import { select, empty, num, chip } from "./studio.js";

function player(src, title, size) {
  const audio = h("audio", { controls: true, preload: "none", src, "aria-label": title });
  const canvas = h("canvas", { width: 660, height: 110, hidden: true, "aria-hidden": "true" });
  const wave = h(
    "button",
    {
      disabled: size > 4 * 1024 * 1024,
      onclick: async () => {
        wave.disabled = true;
        try {
          const response = await fetch(src, { cache: "no-store" });
          if (!response.ok || Number(response.headers.get("Content-Length")) > 4194304) throw Error();
          const decoded = await new OfflineAudioContext(1, 1, 24000).decodeAudioData(await response.arrayBuffer());
          const samples = decoded.getChannelData(0),
            ctx = canvas.getContext("2d");
          const step = Math.max(1, Math.floor(samples.length / 132));
          const peaks = Array.from({ length: 132 }, (_, n) => {
            let peak = 0;
            for (let i = n * step; i < Math.min(samples.length, (n + 1) * step); i++)
              peak = Math.max(peak, Math.abs(samples[i]));
            return peak;
          });
          ctx.fillStyle = "#9986ff";
          const max = Math.max(0.001, ...peaks);
          peaks.forEach((v, i) => {
            const y = Math.max(1, Math.round((51 * v) / max));
            ctx.fillRect(i * 5, 55 - y, 3, 2 * y);
          });
          canvas.hidden = false;
          wave.hidden = true;
        } catch {
          pesan("Bentuk gelombang tidak tersedia.");
          wave.disabled = false;
        }
      },
    },
    size > 4194304 ? "Gelombang > 4 MB" : "Lihat gelombang",
  );
  return h(
    ".player",
    {},
    canvas,
    audio,
    h(
      ".deret",
      {},
      select(
        "Kecepatan",
        ["0.75", "1", "1.25", "1.5"].map((n) => [n, n + "×"]),
        "1",
        (x) => (audio.playbackRate = Number(x)),
      ),
      wave,
    ),
  );
}
function takeCard(t, id, lang, i, blind) {
  const label = (blind ? "Sampel " : "Take ") + String.fromCharCode(65 + i);
  const status = t.issues.length
    ? "Cek sinyal / teks"
    : t.approved === true
      ? "Disetujui di registri"
      : t.approved === false
        ? "Ditolak"
        : "Belum dinilai";
  const score = {};
  const scoreInput = (k, label) =>
    select(label, [["", "—"], ...[1, 2, 3, 4, 5].map((n) => [String(n), n])], "", (x) => (score[k] = x));
  const note = (action) =>
    h(
      "button",
      {
        onclick: async (e) => {
          if (action === "Skor owner" && (!score.natural || !score.emotion)) return pesan("Lengkapi kedua skor.");
          const btn = e.currentTarget;
          btn.disabled = true;
          try {
            const result = await kirim("/api/" + proyek.id + "/catatan", {
              tentang: "Tinjauan suara " + id + " " + lang + " " + t.code,
              teks:
                action +
                (action === "Skor owner"
                  ? " · alami " + score.natural + "/5 · emosi " + score.emotion + "/5"
                  : "") +
                ". Masukan owner saja. Periksa lisensi, bukti penutur asli, versi dan anggaran sebelum tindakan.",
            });
            btn.textContent = "Tersimpan · " + result.nomor;
          } catch (e) {
            btn.disabled = false;
            pesan(e.message);
          }
        },
      },
      action,
    );
  return h(
    ".take",
    {},
    h(".kepala", {}, h("strong", {}, label), !blind && cap(status, t.issues.length ? "bahaya" : "")),
    player("/take/" + proyek.id + "/" + t.code + "?v=" + t.version, label + " " + lang, t.size),
    !blind &&
      h(
        "p.kecil.redup",
        {},
        num(t.seconds) +
          " dtk · puncak " +
          num(t.peak) +
          " dB · render " +
          num(t.elapsed) +
          " dtk · ID " +
          (t.asset || "—"),
      ),
    !blind && t.issues.length > 0 && h("p.peringatan", {}, t.issues.join(", ")),
    !blind &&
      h(
        "details.lipat",
        {},
        h("summary", {}, "Penutur asli · n=" + t.votes + " · alami " + num(t.scores.natural)),
        h(
          "div",
          {},
          Object.entries(t.scores).map(([k, v]) => h("p", {}, k + "  " + num(v) + " / 5")),
        ),
      ),
    !proyek.baca_saja &&
      h(".deret", {}, scoreInput("natural", "Alami"), scoreInput("emotion", "Emosi"), note("Skor owner")),
    !blind &&
      !proyek.baca_saja &&
      h(".deret", {}, note("Usulkan pilih"), note("Usulkan tolak"), note("Minta take baru")),
  );
}

export function voices(d, q) {
  const all = Object.entries(d.lines);
  if (!all.length)
    return [
      kepala("Studio suara"),
      empty("Belum ada naskah", "Siapkan art-source/suara/script.json menggunakan alur sinema."),
      h("a", { href: rute("dokumen", { berkas: "docs/studio/AUDIO.md" }) }, "Buka arahan audio"),
    ];
  let actor = "",
    scene = "",
    word = "",
    key = q.get("line"),
    blind = false;
  const list = h(".lines"),
    panel = h(".voiceDetail"),
    count = h("p.redup", { role: "status" });
  const scenes = [...new Set(all.map(([, l]) => l.scene).filter(Boolean))];
  const options = (items) => [["", "Semua"], ...items.map((k) => [k, k])];
  const input = h("input", {
    placeholder: "Cari dialog…",
    type: "search",
    "aria-label": "Cari dialog",
    oninput: (e) => {
      word = e.target.value.toLowerCase();
      draw();
    },
  });
  const toggle = h(
    "button",
    {
      onclick: () => {
        blind = !blind;
        toggle.textContent = blind ? "Akhiri audisi" : "Audisi tersamar";
        toggle.setAttribute("aria-pressed", String(blind));
        draw();
      },
    },
    "Audisi tersamar",
  );
  function draw() {
    const rows = all.filter(
      ([k, l]) =>
        (!actor || actor === l.speaker) &&
        (!scene || scene === l.scene) &&
        [k, l["id-ID"].text, l["en-US"].text].join(" ").toLowerCase().includes(word),
    );
    count.textContent = rows.length + " dialog";
    const current = rows.find(([k]) => k === key) || rows[0];
    list.replaceChildren();
    if (!current) {
      panel.replaceChildren(empty("Tidak ada dialog", "Coba kata lain."));
      return;
    }
    const [id, line] = current;
    key = id;
    const page = Math.floor(rows.indexOf(current) / 30);
    for (const [k, l] of rows.slice(page * 30, page * 30 + 30))
      list.append(
        h(
          "button.pick",
          {
            "aria-pressed": String(k === id),
            onclick: () => {
              key = k;
              draw();
            },
          },
          h("strong", {}, k + " · " + l.speaker),
          h("span", {}, l.scene),
        ),
      );
    if (rows.length > 30)
      list.append(
        h(
          ".deret",
          {},
          [-1, 1].map((i) =>
            h(
              "button",
              {
                disabled: !rows[(page + i) * 30],
                onclick: () => {
                  key = rows[(page + i) * 30][0];
                  draw();
                  list.scrollTop = 0;
                },
              },
              i < 0 ? "Sebelum" : "Berikut",
            ),
          ),
        ),
      );
    const role = d.actors[line.speaker] || {};
    panel.replaceChildren(
      h(
        "section",
        {},
        h(".deret", {}, chip("wave", "green"), h("h2", {}, line.speaker + "  /  " + id), cap(line.scene)),
        h("p.redup", {}, [line.context, line.intent, line.effect].filter(Boolean).join(" · ")),
        h(
          "details.lipat",
          {},
          h("summary", {}, "Profil & lisensi"),
          h(
            "div",
            {},
            h(
              "p",
              {},
              [
                role.age,
                role.voice,
                role.personality,
                role.style,
                role.range,
                role.delivery,
                role.model,
                role.license,
              ]
                .filter(Boolean)
                .join(" · "),
            ),
            h("p", {}, role.cleared ? "Hak komersial tercatat" : "Hak belum lengkap"),
          ),
        ),
      ),
      h(
        ".voicePair",
        {},
        ["id-ID", "en-US"].map((lang) => {
          const cue = line[lang],
            takes = cue.takes.slice();
          if (blind)
            for (let i = takes.length - 1; i > 0; i--) {
              const j = Math.floor(Math.random() * (i + 1));
              [takes[i], takes[j]] = [takes[j], takes[i]];
            }
          return h(
            "section",
            {},
            h(".eyebrow", {}, lang === "id-ID" ? "INDONESIA  /  ID" : "ENGLISH  /  US"),
            h("blockquote", {}, cue.text || "Belum ditulis"),
            h(
              "p.redup",
              {},
              [
                cue.emotion,
                cue.intensity,
                cue.pace,
                cue.emphasis,
                cue.pause,
                role[lang]?.accent,
                role[lang]?.pronunciation,
              ]
                .filter(Boolean)
                .join(" · "),
            ),
            takes.length
              ? takes.map((t, i) => takeCard(t, id, lang, i, blind))
              : sunyi("Belum ada take yang cocok."),
            !blind && tombolCatatan("Dialog " + id + " " + lang, "Catatan dialog"),
          );
        }),
      ),
    );
  }
  draw();
  const takes = all.flatMap(([, l]) => [...l["id-ID"].takes, ...l["en-US"].takes]);
  return [
    kepala(
      "Studio suara",
      all.length +
        " dialog · " +
        takes.length +
        " take di cache · " +
        takes.filter((t) => t.issues.length).length +
        " bermasalah · " +
        d.stale +
        " perlu dicocokkan",
      toggle,
    ),
    h(
      ".deret",
      {},
      input,
      select("Tokoh", options(Object.keys(d.actors)), actor, (x) => {
        actor = x;
        draw();
      }),
      select("Adegan", options(scenes), scene, (x) => {
        scene = x;
        draw();
      }),
      count,
    ),
    h(".voiceLayout", {}, list, panel),
    sunyi(
      "Audisi mengacak urutan dan menyembunyikan metadata take. Skor dan usulan masuk ke CATATAN.md. Penilaian buta resmi dan ekspor tetap melalui sinema.py.",
    ),
  ];
}

export function cinema(d) {
  const box = h(".library"),
    pair = h(".voicePair"),
    chosen = new Set();
  let filter = "",
    word = "";
  function draw() {
    const found = d.items.filter(
      (a) =>
        (!filter || a.berkas.macam === filter) &&
        [a.nama, a.jenis, a.dipakai, a.berkas.jalur].join(" ").toLowerCase().includes(word),
    );
    box.replaceChildren();
    if (!found.length)
      box.append(empty("Belum ada media yang cocok", "Audio dan klip berasal dari aset, bukti dan bahan rilis."));
    let at = 0;
    function more() {
      for (const a of found.slice(at, at + 24)) {
        const f = a.berkas;
        const compare = h(
          "button",
          {
            onclick: () => {
              if (chosen.has(a)) chosen.delete(a);
              else if (chosen.size === 2) return pesan("Lepas satu pilihan dahulu.");
              else chosen.add(a);
              compare.textContent = chosen.has(a) ? "Lepas" : "Bandingkan";
              pair.replaceChildren(
                ...[...chosen].map((item) =>
                  h(
                    "section",
                    {},
                    h("h3", {}, item.nama),
                    bingkai(item.berkas),
                    h("p.redup", {}, ukuran(item.berkas.ukuran), " · ", waktu(item.berkas.diubah)),
                  ),
                ),
              );
            },
          },
          chosen.has(a) ? "Lepas" : "Bandingkan",
        );
        box.append(
          h(
            "section",
            {},
            h("h3", {}, a.nama),
            cap(a.jenis),
            bingkai(f),
            h(
              "p.redup.kecil",
              {},
              [a.dipakai, a.status, a.lisensi, a.didapat, a.versi_aset, ukuran(f.ukuran)]
                .filter(Boolean)
                .join(" · "),
            ),
            h(".deret", {}, compare, tombolCatatan("Tinjauan media " + f.jalur)),
          ),
        );
      }
      at += 24;
      if (at < found.length)
        box.append(
          h(
            "button",
            {
              onclick: (e) => {
                e.target.remove();
                more();
              },
            },
            "Muat berikutnya",
          ),
        );
    }
    more();
  }
  draw();
  return [
    kepala("Audio & sinema", "Pilih dua versi untuk membandingkan rekaman."),
    h(
      ".deret",
      {},
      h("input", {
        type: "search",
        "aria-label": "Cari media",
        placeholder: "Cari bab, adegan, aset…",
        oninput: (e) => {
          word = e.target.value.toLowerCase();
          draw();
        },
      }),
      select(
        "Jenis",
        [
          ["", "Semua"],
          ["audio", "Audio"],
          ["video", "Video"],
        ],
        filter,
        (x) => {
          filter = x;
          draw();
        },
      ),
    ),
    pair,
    box,
  ];
}
