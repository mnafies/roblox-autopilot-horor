// Penampil model 3D. Dibundel bersama three.js menjadi ../web/pustaka-3d.js (cara membuatnya: README.md di folder ini).
import {
  AnimationMixer, Box3, Clock, Color, DirectionalLight, PerspectiveCamera, PMREMGenerator, Scene, SRGBColorSpace,
  NeutralToneMapping, Vector3, WebGLRenderer, Mesh, MeshStandardMaterial,
} from "three";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { FBXLoader } from "three/addons/loaders/FBXLoader.js";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { OBJLoader } from "three/addons/loaders/OBJLoader.js";

async function muat(url) {
  const ekor = url.split("?")[0].split(".").pop().toLowerCase();
  if (ekor === "fbx") {
    const o = await new FBXLoader().loadAsync(url);
    return { objek: o, gerak: o.animations };
  }
  if (ekor === "obj") {
    const o = await new OBJLoader().loadAsync(url);
    o.traverse((m) => m instanceof Mesh && (m.material = new MeshStandardMaterial({ color: 0xb8bcc8, roughness: 0.6 })));
    return { objek: o, gerak: [] };
  }
  const g = await new GLTFLoader().loadAsync(url);
  return { objek: g.scene, gerak: g.animations };
}

function panggung(lebar, tinggi, kanvas) {
  const gambar = new WebGLRenderer({ antialias: true, alpha: true, canvas: kanvas, preserveDrawingBuffer: !kanvas });
  gambar.setPixelRatio(kanvas ? Math.min(devicePixelRatio, 2) : 1);
  gambar.setSize(lebar, tinggi, false);
  gambar.outputColorSpace = SRGBColorSpace;
  gambar.toneMapping = NeutralToneMapping; // warna aset tetap seperti aslinya
  const adegan = new Scene();
  const pmrem = new PMREMGenerator(gambar);
  adegan.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  adegan.environmentIntensity = 0.55;
  pmrem.dispose();
  const matahari = new DirectionalLight(new Color(0xffffff), 1.5);
  matahari.position.set(3, 6, 5);
  adegan.add(matahari);
  return { gambar, adegan, kamera: new PerspectiveCamera(35, lebar / tinggi, 0.01, 1000) };
}

function bidik(kamera, objek) {
  const kotak = new Box3().setFromObject(objek);
  const pusat = kotak.getCenter(new Vector3());
  const jari = Math.max(kotak.getSize(new Vector3()).length() / 2, 0.001);
  const sempit = Math.min(1, kamera.aspect);
  const jarak = jari / Math.sin((kamera.fov * Math.PI) / 360) / sempit;
  kamera.position.copy(pusat).add(new Vector3(0.75, 0.5, 1).normalize().multiplyScalar(jarak * 0.95));
  kamera.near = jarak / 100;
  kamera.far = jarak * 20;
  kamera.lookAt(pusat);
  kamera.updateProjectionMatrix();
  return pusat;
}

function buang(objek) {
  objek.traverse((m) => {
    m.geometry?.dispose();
    for (const b of [m.material].flat().filter(Boolean)) {
      for (const n of Object.values(b)) n?.isTexture && n.dispose();
      b.dispose();
    }
  });
}

/** Tampilkan model yang bisa diputar. Hasil: { gerak, mainkan(nama | null), tutup() }. */
export async function tampilkan(kanvas, url) {
  const { objek, gerak } = await muat(url);
  const { gambar, adegan, kamera } = panggung(kanvas.clientWidth, kanvas.clientHeight, kanvas);
  adegan.add(objek);
  const kendali = new OrbitControls(kamera, kanvas);
  kendali.target.copy(bidik(kamera, objek));
  kendali.enableDamping = true;
  const pemutar = new AnimationMixer(objek);
  const jam = new Clock();
  gambar.setAnimationLoop(() => {
    const l = kanvas.clientWidth, t = kanvas.clientHeight;
    if (l && t && Math.abs(kamera.aspect - l / t) > 0.001) {
      gambar.setSize(l, t, false);
      kamera.aspect = l / t;
      kamera.updateProjectionMatrix();
    }
    pemutar.update(jam.getDelta());
    kendali.update();
    gambar.render(adegan, kamera);
  });
  let segitiga = 0;
  objek.traverse((m) => m.geometry && (segitiga += (m.geometry.index?.count ?? m.geometry.attributes.position.count) / 3));
  return {
    segitiga: Math.round(segitiga),
    gerak: gerak.map((g) => g.name),
    mainkan(nama) {
      pemutar.stopAllAction();
      const g = gerak.find((x) => x.name === nama);
      if (g) pemutar.clipAction(g).play();
    },
    tutup() {
      gambar.setAnimationLoop(null);
      kendali.dispose();
      buang(objek);
      gambar.dispose();
      gambar.forceContextLoss();
    },
  };
}

let studio, antre = Promise.resolve();

/** Gambar kecil sebuah model, satu per satu dengan satu kanvas, supaya ratusan aset tidak membebani browser. */
export function cuplikan(url) {
  const hasil = antre.then(async () => {
    studio ??= panggung(360, 270);
    const { objek } = await muat(url);
    studio.adegan.add(objek);
    bidik(studio.kamera, objek);
    studio.gambar.render(studio.adegan, studio.kamera);
    const gambar = studio.gambar.domElement.toDataURL("image/webp", 0.85);
    studio.adegan.remove(objek);
    buang(objek);
    return gambar;
  });
  antre = hasil.catch(() => {});
  return hasil;
}
