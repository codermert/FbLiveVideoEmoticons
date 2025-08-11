# FB Live Reactions (Flutter)

Facebook Live benzeri reaksiyon animasyonlarının Flutter ile yeniden yapımı. Bu proje, repodaki eski Android/RxJava2 demosunun davranışını Flutter'da (Dart) bire bir taklit eder:

- Reaksiyon butonlarına tıklayınca butonda kısa bir zıplama/bounce animasyonu
- Ekranın sağından sola doğru kayan emojiler
- X koordinatına göre otomatik ölçeklendirme (1.0 → 0.75 → 0.5)
- Olaylar arasında minimum 300 ms gecikme (backpressure yerine kuyruk + zamanlayıcı)
