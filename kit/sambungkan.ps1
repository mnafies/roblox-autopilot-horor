# Tangan untuk sambungkan.py: klik menu Script Sync di satu jendela Studio. Jangan dijalankan langsung.
# Tiap folder: tulis "PILIH <nama>", tunggu "ok" dari sambungkan.py, lalu klik. Hasilnya "JADI <nama>" atau "GAGAL <nama> <sebab>".
param([int]$ProsesId, [string]$Daftar, [int]$Diam = 20, [int]$Tunggu = 900, [string]$Gambar = "")
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding($false)
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing, System.Windows.Forms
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
# Studio tidak selalu menyebut nama isi submenu. Kalau tingginya hanya satu baris, isinya pasti "Sync to...".
# Folder yang sudah tersambung punya beberapa pilihan, jadi tidak pernah diklik di sini.
function SatuPilihan($m) {
  Jendela | Where-Object {
    $k = $_.Current.BoundingRectangle
    $_.Current.NativeWindowHandle -ne [int]$studio -and $k.Height -lt $m.Height * 1.6 -and $k.Width -gt 40 -and
    [Math]::Abs($k.Y - $m.Y) -lt $m.Height -and ($k.Right -le $m.X + 12 -or $k.X -ge $m.Right - 12)
  }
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

function Explorer {
  $AE::FromHandle($studio).FindAll($Cakup::Descendants, $Semua) |
    Where-Object { $_.Current.AutomationId -like '*ExplorerPlugin' -and $_.Current.BoundingRectangle.Width -gt 60 } |
    Sort-Object { $_.Current.AutomationId.Length } | Select-Object -Last 1
}

# Explorer tidak memberi nama barisnya, jadi baris terpilih dicari dari pita warna sorotnya.
function BarisTerpilih($k) {
  $b = New-Object Drawing.Bitmap ([int]$k.Width), ([int]$k.Height)
  $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen([int]$k.X, [int]$k.Y, 0, 0, $b.Size); $g.Dispose()
  $kena = @()
  for ($y = 0; $y -lt $b.Height; $y++) {
    $n = 0; $jumlah = 0
    for ($x = 4; $x -lt $b.Width - 14; $x += 6) { $c = $b.GetPixel($x, $y); $jumlah++; if ($c.B -gt 130 -and $c.B - $c.R -gt 70) { $n++ } }
    if ($n -gt $jumlah * 0.5) { $kena += $y }
  }
  $b.Dispose()
  if ($kena.Count -ge 8 -and $kena[-1] - $kena[0] -lt 60) { $k.Y + ($kena[0] + $kena[-1]) / 2 }
}

function Potret($nama) {
  if (-not $Gambar -or -not (DiDepan)) { return }  # jangan memotret aplikasi lain
  $l = [Windows.Forms.Screen]::FromHandle($studio).Bounds
  $b = New-Object Drawing.Bitmap $l.Width, $l.Height; $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen($l.X, $l.Y, 0, 0, $b.Size); $g.Dispose(); $b.Save((Join-Path $Gambar "$nama.png")); $b.Dispose()
}

function Tutup { 1..4 | ForEach-Object { if (DiDepan) { [Tangan]::Tombol(0x1B); Start-Sleep -Milliseconds 150 } } }

function Sambung($nama, $folder) {
  $kotak = (Cari 5 'panel Explorer tidak terbuka di Studio' { Explorer }).Current.BoundingRectangle
  [Console]::Out.WriteLine("PILIH $nama"); [Console]::Out.Flush()
  if ([Console]::In.ReadLine() -ne 'ok') { throw 'BATAL folder tidak bisa dipilih' }
  $y = Cari 5 'baris folder tidak terlihat di Explorer' { BarisTerpilih $kotak }
  # Dekat tepi kanan: bagian tengah baris berisi tombol + yang tidak punya menu.
  KlikDi ($kotak.X + $kotak.Width * 0.85) $y $true
  $menu = Cari 5 'menu Script Sync tidak ada' { Menu '^Script Sync' }
  $m = $menu.Current.BoundingRectangle
  KlikTengah $menu
  KlikTengah (Cari 5 'pilihan Sync to tidak ada, mungkin sudah tersambung' { @(Menu '^Sync (to|with)') + @(SatuPilihan $m) })
  $script:titik = $null
  $d = Cari 10 'jendela pemilih folder tidak terbuka' { Dialog }
  # Kotak "Folder:" bernomor 1152 dan tombol utamanya 1, sama di semua bahasa Windows.
  $dh = [IntPtr]$d.Current.NativeWindowHandle
  $kotakIsi = Cari 5 'kotak nama folder tidak ada' { $k = [Tangan]::GetDlgItem($dh, 1152); if ($k -ne [IntPtr]::Zero) { $k } }
  # Jendelanya mengisi kotak ini sendiri setelah terbuka. Alamat yang ditulis terlalu cepat akan tertimpa, dan foldernya nyasar.
  $jam = [Diagnostics.Stopwatch]::StartNew(); $tetap = 0
  while ($tetap -lt 3) {
    if ($jam.Elapsed.TotalSeconds -gt 12) { throw 'TIDAKADA alamat folder tidak mau tetap di kotaknya' }
    $baca = New-Object Text.StringBuilder 1024
    [void][Tangan]::SendMessage($kotakIsi, 0x000D, [IntPtr]1024, $baca)
    if ($baca.ToString() -eq $folder) { $tetap++ } else { $tetap = 0; [void][Tangan]::SendMessage($kotakIsi, 0x000C, [IntPtr]::Zero, $folder) }
    Start-Sleep -Milliseconds 600
    Aman
  }
  Potret "$nama-folder"
  Aman
  [Console]::Out.WriteLine("TEKAN $nama"); [Console]::Out.Flush()
  [void][Tangan]::PostMessage([Tangan]::GetDlgItem($dh, 1), 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
  $jam = [Diagnostics.Stopwatch]::StartNew()
  while ($jam.Elapsed.TotalSeconds -lt 4) {
    Start-Sleep -Milliseconds 400
    if (Pertanyaan) { Potret "$nama-pertanyaan"; throw 'BENTROK Studio bertanya versi mana yang dipakai' }
  }
  Potret "$nama-sesudah"
}

$awal = New-Object Tangan+Titik; $lama = [IntPtr]::Zero; $diubah = $false; $mulai = $false
try {
  foreach ($satu in $Daftar -split '\|') {
    $nama, $folder = $satu -split '=', 2
    for ($coba = 1; $coba -le 3; $coba++) {
      try {
        if (-not $mulai -or $coba -gt 1) {
          TungguSepi
          if (-not $mulai) {
            [void][Tangan]::GetCursorPos([ref]$awal); $lama = [Tangan]::GetForegroundWindow(); $mulai = $true
            Maju
            # Jendela yang sebagian di luar layar membuat klik meleset, jadi diperbesar dulu.
            if (-not [Tangan]::IsZoomed($studio)) { $diubah = $true; [void][Tangan]::ShowWindow($studio, 3); Start-Sleep -Milliseconds 1200 }
          }
        }
        $script:titik = $null
        if (Pertanyaan) { throw 'BENTROK masih ada pertanyaan Studio yang belum dijawab' }
        Maju
        Sambung $nama $folder
        [Console]::Out.WriteLine("JADI $nama"); [Console]::Out.Flush()
        if ([Console]::In.ReadLine() -ne 'ok') { throw 'BATAL Studio tidak mencatat sambungannya' }
        break
      } catch {
        $sebab = $_.Exception.Message
        Potret "$nama-gagal$coba"
        Tutup
        if ($sebab -match '^(TERKUNCI|DIPAKAI|BATAL|BENTROK)' -or $coba -eq 3) { [Console]::Out.WriteLine("GAGAL $nama $sebab"); throw 'selesai' }
      }
    }
  }
} catch { if ($_.Exception.Message -ne 'selesai') { [Console]::Out.WriteLine("GAGAL - $($_.Exception.Message)") } }
finally {
  if ($diubah) { [void][Tangan]::ShowWindow($studio, 9) }
  if ($mulai -and (DiDepan)) {
    [void][Tangan]::SetCursorPos($awal.X, $awal.Y)
    if ($lama -ne [IntPtr]::Zero) { [Tangan]::Tombol(0xE8); [void][Tangan]::SetForegroundWindow($lama) }
  }
}
