# Desktop

::: warning Masih dalam pengembangan
Belum ada `cure new desktop` dan belum ada tutorial langkah demi langkah. Halaman ini menyatakan apa
yang terbukti dan apa yang tidak dalam sebuah percobaan pada 20 Desember 2026.
:::

## Yang sudah bisa hari ini

Proyek console dengan paket [Avalonia](https://avaloniaui.net) (12.2.2) dipublish dengan
`cure publish --target win-x64` dan membuka jendela di Windows 11:

| Yang diukur | Nilai |
| --- | --- |
| Executable | 17,48 MB |
| Library native di sampingnya (3 berkas) | 18,0 MB |
| Memory dengan satu jendela kosong | 113 MB |

Jendelanya ditulis dengan C# saja, tanpa berkas XAML.

## Yang belum terbukti

- Linux dan macOS: belum dicoba.
- Berkas XAML dan data binding: belum dicoba.
- `cure smoke` hanya membuktikan programnya mulai; ia tidak membuka jendela.
- WinForms dan WPF: belum dicoba.

## Yang belum ada

- templat proyek dan tutorial;
- uji smoke yang menampilkan jendela lalu menutupnya;
- keputusan library UI mana yang didukung Cure.
