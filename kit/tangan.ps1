# Bagian bersama untuk skrip yang mengklik di Roblox Studio. Dipanggil dengan ". tangan.ps1", tidak dijalankan langsung.
# Pemanggil menyediakan $ProsesId, $Diam, $Tunggu, dan $Gambar.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding($false)
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing, System.Windows.Forms, WindowsBase
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Threading;
public static class Tangan {
  public struct Titik { public int X; public int Y; }
  struct Akhir { public uint c; public uint t; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out Titik p);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  [DllImport("user32.dll")] static extern void keybd_event(byte v, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref Akhir l);
  [DllImport("kernel32.dll")] static extern uint GetTickCount();
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, System.Text.StringBuilder l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static double Diam() { Akhir l = new Akhir(); l.c = 8; GetLastInputInfo(ref l); return unchecked(GetTickCount() - l.t) / 1000.0; }
  public static uint Pemilik(IntPtr h) { uint p; GetWindowThreadProcessId(h, out p); return p; }
  public static void Tombol(byte v) { keybd_event(v, 0, 0, UIntPtr.Zero); keybd_event(v, 0, 2, UIntPtr.Zero); }
  public static void Klik(bool kanan) { uint f = kanan ? 8u : 2u; mouse_event(f, 0, 0, 0, UIntPtr.Zero); Thread.Sleep(40); mouse_event(f * 2, 0, 0, 0, UIntPtr.Zero); }
}
'@
[void][Tangan]::SetProcessDPIAware()
$AE = [Windows.Automation.AutomationElement]; $Cakup = [Windows.Automation.TreeScope]
$Jenis = [Windows.Automation.ControlType]; $Semua = [Windows.Automation.Condition]::TrueCondition
$studio = (Get-Process -Id $ProsesId).MainWindowHandle
$script:titik = $null

function Syarat($sifat, $nilai) { New-Object Windows.Automation.PropertyCondition($sifat, $nilai) }
function DiDepan { [Tangan]::Pemilik([Tangan]::GetForegroundWindow()) -eq $ProsesId }
function Terkunci { [bool](Get-Process LogonUI -ErrorAction SilentlyContinue) }

function TungguSepi {
  $jam = [Diagnostics.Stopwatch]::StartNew()
  while ($true) {
    if (Terkunci) { throw 'TERKUNCI layar komputer terkunci' }
    if ([Tangan]::Diam() -ge $Diam) { return }
    if ($jam.Elapsed.TotalSeconds -gt $Tunggu) { throw 'DIPAKAI mouse atau keyboard terus dipakai' }
    Start-Sleep -Milliseconds 500
  }
}

function Maju {
  if ([Tangan]::IsIconic($studio)) { [void][Tangan]::ShowWindow($studio, 9); Start-Sleep -Milliseconds 800 }
  # Windows hanya memberi layar depan ke program yang baru saja mengirim masukan.
  foreach ($kunci in 0xE8, 0x12) {
    if (DiDepan) { break }
    [Tangan]::Tombol($kunci); [void][Tangan]::SetForegroundWindow($studio); Start-Sleep -Milliseconds 500
  }
  if (-not (DiDepan)) { throw 'DEPAN Studio tidak bisa dibawa ke depan' }
}

function Aman {
  if (-not (DiDepan)) { throw 'DISELA jendela lain maju ke depan' }
  if ($script:titik) {
    $p = New-Object Tangan+Titik; [void][Tangan]::GetCursorPos([ref]$p)
    if ([Math]::Abs($p.X - $script:titik[0]) + [Math]::Abs($p.Y - $script:titik[1]) -gt 6) { throw 'DISELA mouse digerakkan' }
  }
}

function KlikDi($x, $y, [bool]$kanan = $false) {
  Aman
  [void][Tangan]::SetCursorPos([int]$x, [int]$y); $script:titik = @([int]$x, [int]$y)
  Start-Sleep -Milliseconds 150; Aman
  [Tangan]::Klik($kanan)
}

function KlikTengah($e) { $k = $e.Current.BoundingRectangle; KlikDi ($k.X + $k.Width / 2) ($k.Y + $k.Height / 2) }

function Cari($detik, $sebab, [scriptblock]$cara) {
  $jam = [Diagnostics.Stopwatch]::StartNew()
  do {
    Aman
    $e = try { & $cara | Select-Object -First 1 } catch [Windows.Automation.ElementNotAvailableException] { $null }
    if ($e) { return $e }
    Start-Sleep -Milliseconds 200
  } while ($jam.Elapsed.TotalSeconds -lt $detik)
  throw "TIDAKADA $sebab"
}

function Jendela { $AE::RootElement.FindAll($Cakup::Children, (Syarat $AE::ProcessIdProperty $ProsesId)) }
function Menu($pola) {
  Jendela | Where-Object { $_.Current.NativeWindowHandle -ne [int]$studio } |
    ForEach-Object { $_.FindAll($Cakup::Descendants, (Syarat $AE::ControlTypeProperty $Jenis::MenuItem)) } |
    Where-Object { $_.Current.Name -match $pola -and $_.Current.BoundingRectangle.Width -gt 0 }
}
function Dialog {
  $d = $AE::FromHandle([Tangan]::GetForegroundWindow())
  if ($d.Current.NativeWindowHandle -ne [int]$studio -and $d.Current.ProcessId -eq $ProsesId) { $d }
}

# Jendela "Instances in Studio don't match files on disk". Pilihan bawaannya menghapus berkas di disk dan tombolnya tidak bisa
# dibaca, jadi skrip ini tidak pernah mengkliknya.
function Pertanyaan {
  $jalan = [Windows.Automation.TreeWalker]::ControlViewWalker
  $e = $jalan.GetFirstChild($AE::FromHandle($studio))
  while ($e) { if ($e.Current.ControlType -eq $Jenis::Window) { return $e }; $e = $jalan.GetNextSibling($e) }
}

function Potret($nama) {
  if (-not $Gambar -or -not (DiDepan)) { return }  # jangan memotret aplikasi lain
  $l = [Windows.Forms.Screen]::FromHandle($studio).Bounds
  $b = New-Object Drawing.Bitmap $l.Width, $l.Height; $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen($l.X, $l.Y, 0, 0, $b.Size); $g.Dispose(); $b.Save((Join-Path $Gambar "$nama.png")); $b.Dispose()
}

# Banyak jendela Studio digambar sendiri dan tidak menyebut nama tombolnya. Tulisannya dibaca dengan OCR bawaan Windows.
function Siapkan-Ocr {
  if ($script:ocr) { return }
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  [void][Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
  [void][Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
  [void][Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
  $script:tugas = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
      $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
  $script:ocr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
  if (-not $script:ocr) { throw 'OCR Windows tidak punya bahasa untuk membaca layar' }
}
function Hasil($op, $jenis) { $k = $script:tugas.MakeGenericMethod($jenis).Invoke($null, @($op)); [void]$k.Wait(20000); $k.Result }

# Setiap baris tulisan di layar Studio, dengan letaknya di layar. $k membatasi daerahnya.
function Baca($k = $null) {
  Siapkan-Ocr
  if (-not $k) { $k = $AE::FromHandle($studio).Current.BoundingRectangle }
  $x = [Math]::Max(0, [int]$k.X); $y = [Math]::Max(0, [int]$k.Y)
  $b = New-Object Drawing.Bitmap ([int]$k.Width), ([int]$k.Height)
  $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($x, $y, 0, 0, $b.Size); $g.Dispose()
  $m = New-Object IO.MemoryStream; $b.Save($m, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); $m.Position = 0
  $alir = [System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($m)
  $d = Hasil ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($alir)) ([Windows.Graphics.Imaging.BitmapDecoder])
  $s = Hasil ($d.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
  $r = Hasil ($script:ocr.RecognizeAsync($s)) ([Windows.Media.Ocr.OcrResult])
  $m.Dispose()
  foreach ($l in $r.Lines) {
    $w = @($l.Words); $kiri = $w[0].BoundingRect; $kanan = $w[-1].BoundingRect
    [pscustomobject]@{ Teks = $l.Text; X = $x + $kiri.X; Y = $y + $kiri.Y; Lebar = $kanan.X + $kanan.Width - $kiri.X; Tinggi = $kiri.Height }
  }
}
function KlikTeks($t) { KlikDi ($t.X + $t.Lebar / 2) ($t.Y + $t.Tinggi / 2) }

# Buka menu File lalu pilih satu butir. Tulisannya harus sama persis, supaya Publish tidak tertukar dengan Publish As.
function MenuFile($butir) {
  $r = $AE::FromHandle($studio).Current.BoundingRectangle
  $atas = New-Object Windows.Rect ([Math]::Max(0, $r.X)), ([Math]::Max(0, $r.Y)), 700, 45
  $file = Cari 5 'menu File tidak terbaca' { Baca $atas | Where-Object { $_.Teks -match '^File\b' } }
  $daerah = New-Object Windows.Rect ([Math]::Max(0, $r.X)), ([Math]::Max(0, $r.Y) + 45), 330, 780
  # Klik pertama kadang hanya mengaktifkan jendelanya.
  for ($i = 1; $i -le 3; $i++) {
    KlikDi ($file.X + 10) ($file.Y + $file.Tinggi / 2)
    Start-Sleep -Milliseconds 900
    $isi = @(Baca $daerah)
    if ($isi | Where-Object { $_.Teks -match '^Close Place' }) { break }
  }
  $pilih = $isi | Where-Object { $_.Teks.Trim() -ceq $butir } | Select-Object -First 1
  if (-not $pilih) { throw "TIDAKADA pilihan $butir tidak ada di menu File" }
  KlikTeks $pilih
}

function Tutup { 1..4 | ForEach-Object { if (DiDepan) { [Tangan]::Tombol(0x1B); Start-Sleep -Milliseconds 150 } } }
