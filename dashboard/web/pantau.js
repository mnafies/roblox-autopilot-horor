const input = document.querySelector("#kode"),
  button = document.querySelector("button");
const statusText = document.querySelector("[role=status]"),
  out = document.querySelector("section");
let token = "",
  timer;
async function read() {
  const current = token;
  if (!current) return;
  try {
    const r = await fetch("/ringkas", { headers: { "X-Pantau": current }, cache: "no-store" });
    if (!r.ok) throw Error();
    const d = await r.json();
    if (token !== current) return;
    out.hidden = false;
    out.replaceChildren(
      ...[
        d.platform || "Belum terikat",
        [
          "Ide",
          "Arah",
          "Rancangan",
          "Persiapan",
          "Prototipe",
          "Contoh jadi",
          "Fitur lengkap",
          "Isi lengkap",
          "Calon rilis",
          "Siap review",
          "Siap publik",
          "Terbit",
        ][d.stage] || "Tahap belum ada",
        d.progress.terbukti + " / " + d.progress.total + " tugas terbukti",
        d.active + " dalam proses",
        d.blocked + " terhambat",
        d.approvals + " menunggu owner",
      ].map((s) => {
        const row = document.createElement("p");
        row.textContent = s;
        return row;
      }),
    );
    statusText.textContent = "Diperiksa " + new Date().toLocaleTimeString("id-ID");
    button.textContent = "Putuskan";
    input.disabled = true;
    timer = setTimeout(read, 15000);
  } catch {
    if (token !== current) return;
    token = "";
    input.disabled = false;
    button.textContent = "Hubungkan";
    statusText.textContent = "Terputus. Data mungkin usang. Periksa kode dan koneksi.";
  }
}
button.onclick = () => {
  clearTimeout(timer);
  if (token) {
    out.hidden = true;
    out.replaceChildren();
    input.disabled = false;
    token = "";
    button.textContent = "Hubungkan";
    statusText.textContent = "";
    return;
  }
  token = input.value.trim();
  input.value = "";
  read();
};
