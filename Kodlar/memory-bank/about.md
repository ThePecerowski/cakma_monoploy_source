--[[

Yapılacaklar

1) Başlangıç ta ki UI da olaacaklar;
  1. Oda Açma;
     1 oda kişi sayısı belirlenecek ardından şifre belirlenecek en sonda ise başlat butuonuna basılraka oda başlatılacak
  2. Odaya katılma;
     1. Oradna oyuna katıl seçilecek
     2. Oyuncu oday gir buttonuhna tıkladığı an  bir şifre inputu girecek
     3. Oyuncu şifreyi girdiği an oyuna girebiliecel
     4. Bu kısımda ki kontroller;
       1. Oda sınırı dolu mu
       2. Oda şifrei doğru mu
       3. 30 saniye içerisinde bağlanabiliecek mi eğer yapamz ise timeout yiyecek
       4. Oyuncular oyun bölgesine gönderilir ve kameralar monoply bakış açısına göre ayarlanır. 


2) Oyun başlangıçı
  1. belirlenen oyuncu sayısının dolmuş olması zorunludur. 
  2. belirlenen oyuncu sayısı karşılanmış ise 30 saniyelik bir sayaç başlar ve sayaç bittiğinde oyun başlar
  3. Oyuncular oyun bölgesine gönderilir ve kameralar monoply bakış açısına göre ayarlanır. 
  4. Oda nın kurucusu onayı ile oyun başlar 
 
3) Oyun sırası
  1. sistem tüm oyucuların zar atma sırasını rastgele belirleyecek.
  2.Sırayla zar atılır ve zaralr tamamen rastgele gelir.
  3. Sistem oyuncuya gelen zarlaın toplamına göre oyuncuyu yolda sırayla ilerletir. 

 
4) Oyuncunun geldiği alanlar nasıl tespit edilecek 
  1. Oyuncunun taşı bir şeyin üstüne sistem tarafından sabit bir algoritma ile atılacak. İlerlenecek yol sayısı kalmadığında ise oyuuncun mevcut yol indexi hesaplanacak ve o index de ki değer işlenecek.
5) Oyuncu elementleri
  1. her oyuncu nun bir parası olacak bu para - değerlere inebilir olacak
  
6) Oyun sırasında olacaklar
  1. Oyuncu yolda geldiği ve arsa olan her index de eğer arsa boş ise para karşılığıunda belli seviyelerede satın alabilir 
  2. Oyuncu nun geldiği index eğer dolu ise index in cost değerini owner a verir ve oyuncu bu sayede para öder
  3. Oyuncu nun geldiği inddex eğer dolu ise cost u ownera verdiği zaman eğer oyuncu nun yeterli parası var ise o arasyı o owner dan alıp kendi ownerlığında para karşılığında geçirebilir yani satın alabilir. 
  4. Oyuncu nun geldiği index ler event ise ve eventin değerine göre bir event gerçekleşir. 
  5. Oyuncu nun geldiği index eğer fabrika ise ve boş ise orayı satın alabilir ama eğer dolu ise ownerra cost verilir fabrika alar asla ownerdan sstın alaınamaz bir kere satın alınır ve onda kalır. 

7) Eventler
  1. Hapishaneye git -- Oyuncu hapishaneye düşer ne para kaybeder ne de bir şey kazanır sadece tur sırası hapse düşdükten sonra kendisibne tekrar gelir ise ona para karşlığıdna ıkma veya zarı 6 atarak çıkma seçenekleri UI olarak sunulur
  2. Şans Parası -- Şans parası olan indexler oyuncudan bir şans parası atmasını ister rastgele bir event gelir ve gelen event ise gerçekleşir ve oyuıncunun gerçekleştirmesi beklenir;
    1. Şans parası eventleri ise şunlardır;
       1. 1000 tl kazan
       2. 1000 tl her kese ver
       3. total_money (toplam oyuncunun elinde ki para) değerinin %50 kadarını oyunculara rastgele değerler ile dağıt
       4. Bir oyuncunun bir arsasını yok et (bu işlem o arsanın owner değerini tekrar dan null a çeker)
       5. Bir oyuncunun arasıın değerini düşür %20 (o index in cost değeri düşer)
       6. Bir oyuncunun arasıın değerini artır %20 (o index in cost değeri artırılır)
       7. Bir oyuncunun arsasını kendine aktar (seçilen index ın ownerlığı oyuncuya aktarılır)
       8. Bir oyuncunun arasını başka bir oyuncuya ver (seçilen index ın ownerlığı başka oyuncuya aktarılır)
       9. 1000 tl kaybed
       10. herkesten 1000 tl al.
       11. Bir oyuncuyu yolda istediğin yere at (seçien oyuncunun indexini seçilen index ile değiştirilir)
       12. Bir oyuncuyu hapse gönder
       13. Bir oyuncunun fabrikasını yok et (seçilen index ın owner değerini tekrar dan dan null a çeker)
       14. Bir oyuncunun fabrikasını başka bir oyuncuya ver (seçilen index ın ownerlığı başka oyuncuya aktarılır)
       15. Bir oyuncunun fabrikasını kendine aktar (seçilen index ın ownerlığı oyuncuya aktarılır)
       
barcanaksu2
silikon
tugra	
recep ivedik

--]]

## oyuncu bakış açısı bütün oyuncular 
1. bütün oyuncular haritaya çapraz kuş bakışı açısı ile bakacaktır. 