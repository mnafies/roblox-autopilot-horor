// Dimuat sebelum halaman digambar, supaya tidak berkedip.
try {
  const tema = localStorage.getItem("tema");
  if (tema) document.documentElement.dataset.tema = tema;
} catch {}
