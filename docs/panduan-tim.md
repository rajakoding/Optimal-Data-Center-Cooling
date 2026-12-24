# Panduan Tim (Bahasa Indonesia)

Untuk anggota tim: cara memahami proyek ini. File ini **catatan internal**.
Hapus sebelum submit, karena dokumentasi lomba harus berbahasa Inggris.

## 1. Proyek ini tentang apa

Server di data center menghasilkan panas. Kalau terlalu panas, server rusak.
Mendinginkannya butuh listrik, dan listrik punya jejak karbon. Pertanyaannya:

> Bisakah controller yang lebih pintar menjaga server tetap aman dengan listrik
> pendinginan yang lebih sedikit?

Kita menjawabnya dengan **simulasi** di MATLAB/Simulink. Tidak ada data center
sungguhan dan tidak ada data pengukuran.

## 2. Sistem yang disimulasikan

```
server panas
   │  panas pindah ke air lewat cold plate
   ▼
air hangat ──pompa──► dry cooler (kipas, buang panas ke udara luar)
                          │
                          ▼
                      chiller (kompresor, dipakai kalau dry cooler tidak cukup)
                          │
                          ▼
                      air dingin kembali ke server
```

| Komponen | Analogi | Listriknya |
|---|---|---|
| Pompa | Mengalirkan air | Konstan, sekitar 1,6 kW |
| Dry cooler | Radiator mobil dengan kipas | Kipas: kecepatan 2× butuh daya 8× |
| Chiller | Kulkas besar | Mahal, apalagi saat udara luar panas |

Dua batas yang tidak boleh dilanggar:

- suhu server maksimal **75 °C**
- suhu air masuk server **25 sampai 32 °C** (terlalu dingin bisa mengembun)

Satu hal penting: chip yang lebih panas "bocor" listrik lebih banyak
(*leakage*). Jadi menjalankan server lebih hangat menghemat chiller, tetapi
server sendiri memakai listrik sedikit lebih banyak.

## 3. Tiga controller yang dibandingkan

**Termostat (baseline).** Seperti AC lama: suhu lewat batas → nyalakan penuh
pada level tertentu, suhu turun → matikan. Sederhana, sering nyala-mati.

**PI.** Seperti cruise control: makin jauh suhu dari target, makin kuat
pendinginannya, halus. Kipas dulu, chiller menyusul kalau kipas tidak cukup.
Tidak tahu apa yang akan terjadi.

**MPC.** Punya *model* sistemnya di dalam kepala. Setiap 5 menit ia mencoba
banyak rencana kipas dan chiller untuk 1 jam ke depan, memilih yang listriknya
paling sedikit tanpa melanggar batas, lalu menjalankan langkah pertamanya saja.
Lima menit kemudian dihitung ulang.

**Koreksi salah model.** Model di kepala MPC tidak pernah persis. Karena itu
setiap 5 menit ia membandingkan "suhu yang saya perkirakan" dengan "suhu yang
terukur", lalu menambahkan selisihnya ke perkiraan berikutnya. Tanpa ini, MPC
melanggar batas suhu lama sekali kalau servernya ternyata lebih sulit
didinginkan daripada perkiraan.

## 4. Cara menjalankan

Buka MATLAB di folder repo, lalu:

```matlab
addpath MATLAB Simulink
run_project              % cek cepat
run_project("full")      % semua hasil, butuh beberapa jam
```

Untuk melihat model, buka `Simulink/mpcControl.slx`.

## 5. Peta file

| Mau tahu tentang | Baca | Kodenya |
|---|---|---|
| Model fisik | [model.md](model.md) | `plantParameters.m`, `buildPlantModel.m` |
| Termostat | [baseline.md](baseline.md) | `buildBaselineModel.m`, `tuneBaseline.m` |
| PI dan MPC | [controllers.md](controllers.md) | `buildPIModel.m`, `buildMPCModel.m`, `mpcCost.m`, `mpcConstraints.m`, `estimateDisturbance.m` |
| Hasil | [evaluation.md](evaluation.md) | `compareControllers.m`, `performanceEnvelope.m`, `sensitivityAnalysis.m` |
| Sumber angka | [literature.md](literature.md) | |
| Aturan lomba | [requirements.md](requirements.md) | |

## 6. Hasil utama

<!-- RESULTS -->
_Sedang dihitung ulang._

## 7. Pertanyaan yang mungkin ditanya juri

**Data bebannya dari mana?**
Sintetis, kami buat sendiri dengan siklus harian. Bukan pengukuran. Suhu udara
mengikuti data iklim Jakarta.

**Modelnya sudah divalidasi?**
Hanya dicek secara fisika (keseimbangan energi, respons yang masuk akal).
Belum dibandingkan dengan data center sungguhan.

**Kenapa MPC lebih hemat?**
Ia punya model, jadi tahu kombinasi kipas dan chiller mana yang paling murah
dan bisa berjalan dekat batas suhu dengan aman. Termostat tidak tahu biayanya.

**Apa gunanya prakiraan cuaca dan beban?**
Di sistem kita hampir tidak ada. Jangan mengklaim sebaliknya.

**Kenapa pakai MPC kalau PI sudah cukup bagus?**
Jawab jujur dengan angka di bagian 6: PI jauh lebih sederhana dan tahan salah
model; MPC lebih hemat tetapi lebih rumit.

**Bagian mana yang dibuat AI?**
Sebagian besar kode dan dokumen ditulis Claude Code. Tim wajib memeriksa dan
memahami, lalu mencatatnya di [genai-log.md](genai-log.md).

## 8. Latihan supaya benar-benar paham

Kerjakan berurutan. Kalau bisa menjelaskan jawabannya ke teman, berarti paham.

1. Jalankan `run_project`. Berapa kWh tiap controller di skenario S1?
2. Buka `docs/results/*_worst_case.png`. Apa beda bentuk grafik termostat, PI,
   dan MPC? Mengapa?
3. Ubah `server.maxTemp` di `plantParameters.m` menjadi 70, jalankan lagi, lalu
   kembalikan. Apa yang terjadi pada energi?
4. Di `mpcParameters.m` set `disturbanceGain = 0`, lalu jalankan
   `sensitivityAnalysis("mpc_forecast")`. Kasus mana yang melanggar batas?
   Kembalikan ke 0,3 dan hapus hasil percobaanmu (`git checkout docs/results`
   setelah semua sudah di-commit).
5. Baca `mpcCost.m` dan `mpcConstraints.m`. Apa yang diminimalkan, dan apa yang
   dilarang?

Setelah memeriksa satu baris di [genai-log.md](genai-log.md), ganti "Pending"
dengan nama kalian dan apa yang dicek. Jangan diisi kalau belum dicek.

## 9. Yang harus dikerjakan manusia

- [ ] Pastikan semua anggota memenuhi syarat dan daftar di halaman lomba
- [ ] Review isi repo dan isi `genai-log.md`
- [ ] Baca teks lengkap referensi 9–11 di [literature.md](literature.md)
- [ ] Rekam video memakai [video-script.md](video-script.md)
- [ ] Hapus file ini, lalu push ke repo utama
- [ ] Kirim form lomba paling lambat 23 Februari 2027
