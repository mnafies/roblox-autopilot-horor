# Tangan untuk terbitkan.py: membuat experience DEV baru (-Mode buat), atau publish versi berikutnya (-Mode versi).
# Jangan dijalankan langsung. Hasilnya "TEKAN" tepat sebelum sesuatu dikirim ke Roblox, lalu "JADI" atau "GAGAL <sebab>".
param([int]$ProsesId, [ValidateSet("buat", "versi")][string]$Mode, [string]$Nama, [int]$Diam = 20, [int]$Tunggu = 900, [string]$Gambar = "")
. "$PSScriptRoot\tangan.ps1"

function JendelaTerbit { Pertanyaan | Where-Object { $_.Current.Name -match '^Publish' } }
function Teks($pola) { Baca $script:kotak | Where-Object { $_.Teks -match $pola } }

# Sakelar Studio hijau saat menyala. Letaknya sejajar dengan tulisannya, di kolom kanan.
function Nyala($label) {
  $b = New-Object Drawing.Bitmap 70, 30; $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen([int]($script:kotak.X + 255), [int]($label.Y + $label.Tinggi / 2 - 15), 0, 0, $b.Size); $g.Dispose()
  $n = 0
  for ($x = 0; $x -lt 70; $x += 3) { for ($y = 0; $y -lt 30; $y += 3) { $c = $b.GetPixel($x, $y); if ($c.G -gt 120 -and $c.G - $c.R -gt 70) { $n++ } } }
  $b.Dispose(); $n -gt 15
}
function Matikan($nama) {
  for ($i = 1; $i -le 3; $i++) {
    $label = Cari 5 "sakelar $nama tidak ada" { Teks "^$nama" }
    if (-not (Nyala $label)) { return }
    KlikDi ($script:kotak.X + 287) ($label.Y + $label.Tinggi / 2)
    Start-Sleep -Milliseconds 800
  }
  throw "TIDAKADA sakelar $nama tidak mau mati"
}

function Buat {
  MenuFile 'Publish'
  $j = Cari 15 'jendela Publish Experience tidak terbuka' { JendelaTerbit }
  $script:kotak = $j.Current.BoundingRectangle
  # Jendela rilis ke umum juga berjudul Publish. Hanya halaman pembuatan experience yang punya "Basic Info".
  [void](Cari 15 'ini bukan halaman membuat experience baru' { Teks '^Basic Info' })
  $isi = Cari 8 'kotak nama tidak terbaca' { Teks '^Untitled Experience' }
  # Ctrl+A kadang tidak diterima kotak ini, lalu namanya tercampur. Jadi dikosongkan dari ujung, dibaca lagi, dan diulang kalau salah.
  $rapi = { param($t) ($t -replace '[^A-Za-z0-9]', '').ToLower() }
  $namaBenar = { Baca $script:kotak | Where-Object { (& $rapi $_.Teks) -eq (& $rapi $Nama) } }
  for ($i = 1; $i -le 3; $i++) {
    KlikTeks $isi; Start-Sleep -Milliseconds 400; Aman
    [Windows.Forms.SendKeys]::SendWait('{END}'); Start-Sleep -Milliseconds 150; Aman
    [Windows.Forms.SendKeys]::SendWait('{BACKSPACE 60}'); Start-Sleep -Milliseconds 400; Aman
    [Windows.Forms.SendKeys]::SendWait(($Nama -replace '([+^%~(){}\[\]])', '{$1}')); Start-Sleep -Milliseconds 700
    if (& $namaBenar) { break }
  }
  Matikan 'Team Create'
  Matikan 'Data Sharing'
  [void](Cari 5 'nama yang terbaca tidak sama dengan yang diminta' $namaBenar)
  [void](Cari 3 'pemiliknya bukan akun sendiri' { Teks '^Me\b' })
  Potret 'terbit-1'
  [Console]::Out.WriteLine('TEKAN'); [Console]::Out.Flush()
  KlikTeks (Cari 3 'tombol Next tidak ada' { Teks '^(Next|Create|Save)$' })
  TutupAudiens 45
}

# Sesudah publish, Studio bisa membuka jendela "Manage audience". Di sana ada "Release publicly" dan "Continue" untuk merilis ke
# umum. Yang boleh ditekan hanya Done.
function TutupAudiens($detik) {
  $jam = [Diagnostics.Stopwatch]::StartNew()
  while ($jam.Elapsed.TotalSeconds -lt $detik) {
    Start-Sleep -Milliseconds 700
    $j = Pertanyaan
    if (-not $j) { continue }
    if ($j.Current.Name -eq 'Publish Experience') { continue }
    if ($j.Current.Name -ne 'Manage audience') { Potret 'terbit-asing'; throw "BENTROK muncul jendela yang tidak dikenal: $($j.Current.Name)" }
    $script:kotak = $j.Current.BoundingRectangle
    $selesai = @(Teks '^Done$')
    if ($selesai.Count -eq 1) { Potret 'terbit-audiens'; KlikTeks $selesai[0]; Start-Sleep -Milliseconds 1200; if (-not (Pertanyaan)) { return } }
  }
  if (Pertanyaan) { throw 'BENTROK jendela sesudah publish tidak bisa ditutup' }
}

function Versi {
  [Console]::Out.WriteLine('TEKAN'); [Console]::Out.Flush()
  MenuFile 'Publish'
  TutupAudiens 8
}

$awal = New-Object Tangan+Titik; $lama = [IntPtr]::Zero; $diubah = $false
try {
  TungguSepi
  [void][Tangan]::GetCursorPos([ref]$awal); $lama = [Tangan]::GetForegroundWindow()
  if (Pertanyaan) { throw 'BENTROK masih ada jendela Studio yang belum ditutup' }
  Maju
  if (-not [Tangan]::IsZoomed($studio)) { $diubah = $true; [void][Tangan]::ShowWindow($studio, 3); Start-Sleep -Milliseconds 1200 }
  if ($Mode -eq 'buat') { Buat } else { Versi }
  [Console]::Out.WriteLine('JADI')
} catch { Potret 'terbit-gagal'; [Console]::Out.WriteLine("GAGAL $($_.Exception.Message)") }
finally {
  if ($diubah) { [void][Tangan]::ShowWindow($studio, 9) }
  if ($lama -ne [IntPtr]::Zero -and (DiDepan)) {
    [void][Tangan]::SetCursorPos($awal.X, $awal.Y)
    [Tangan]::Tombol(0xE8); [void][Tangan]::SetForegroundWindow($lama)
  }
}
