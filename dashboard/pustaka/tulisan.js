// Markdown yang aman. Dibundel menjadi ../web/pustaka-tulisan.js.
import DOMPurify from "dompurify";
import { Marked } from "marked";

const marked = new Marked({ gfm: true, renderer: { checkbox: ({ checked }) => (checked ? "☑ " : "☐ ") } });
const ATURAN = {
  USE_PROFILES: { html: true },
  FORBID_TAGS: ["style", "form", "input", "button", "textarea", "select", "iframe", "video", "audio", "source", "picture"],
  FORBID_ATTR: ["style", "id", "name", "class", "srcset", "autofocus"],
};

/** Markdown menjadi DocumentFragment tanpa skrip, formulir, atau gaya. */
export function tulisan(teks, sebaris = false) {
  const kotor = sebaris ? marked.parseInline(teks) : marked.parse(teks);
  return DOMPurify.sanitize(kotor, { ...ATURAN, RETURN_DOM_FRAGMENT: true });
}
