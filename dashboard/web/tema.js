// Dimuat sebelum halaman digambar, supaya tidak berkedip.
try {
  const tema = localStorage.getItem("tema");
  document.documentElement.dataset.tema = tema === "terang" ? "terang" : "gelap";
} catch {}
