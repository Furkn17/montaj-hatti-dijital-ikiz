% ==========================================================================
% DOSYA    : kinematik_1_hat_plani.m
% GRUP     : KINEMATIK (ADIM 1)  (1/1)
% GOREVI   : Hattin hareket planini cikarir: ters kinematik, duz cizgi yollar (MoveL),
%            yumusak eklem hareketleri (MoveJ) ve tum hattin zaman cizelgesi.
%            Plani 3B sahnede oynatir ve Simulink icin dosyaya kaydeder.
% KULLANAN : PROJE_CALISTIR (SECIM 1, 2)
% ==========================================================================
%% FABRIKA ADIM 1 - Otomobil montaj hatti dijital ikizi (dunya + 3 robot + ters kinematik)
% -------------------------------------------------------------------------
% Bu script:
%   1) Fabrika dunyasini kurar: epoksi zemin, kizakli konveyor, SUV govdesi,
%      kapi rafi, guvenlik citli 3 robot hucresi, kontrol dolaplari ve
%      isik kuleleri (dunya_1_fabrika_ortam.m, dunya_2_araba.m).
%   2) Kendi tasarladigimiz 6 eksenli robotu (robot_1_model.m) detayli
%      3B govdesiyle (robot_3_gorsel_olustur.m) 3 kez kullanir:
%        Robot 1 - Istasyon 1 : kapiyi raftan alip govdeye takar (al-birak)
%        Robot 2 - Istasyon 2 : takilan kapiyi kenarlarindan 8 punta kaynakla sabitler
%        Robot 3 - Istasyon 3 : kamera ile kalite kontrol taramasi yapar
%   3) Her hedef icin ters kinematik (IK) cozer; kisa hareketleri duz
%      cizgide (MoveL), uzun hareketleri eklem uzayinda (MoveJ) yapar.
%   4) Tum hatti zaman cizelgesine gore animasyonla oynatir, ekranda canli
%      bilgi paneli (HUD) gosterir.
%   5) Eklem acilarini kaydeder (Adim 2'de Simulink'e referans olacak)
%      ve rapor icin grafik cizer.
%
% Calistirma: tum .m dosyalari ayni klasorde olmali.
% Gerekli: Robotics System Toolbox
% -------------------------------------------------------------------------
% Ayarlar PROJE_CALISTIR.m'den gelebilir; gelmezse asagidaki varsayilanlar kullanilir.
% NEDEN: Temiz baslangic; PROJE_CALISTIR'dan gelen ayarlar korunur.
clearvars -except VIDEO_KAYDET KAMERA_TAKIP HATALI_ARABA ATLANAN_KAYNAK
clc; close all;

% Script dogrudan calistirilirsa da calissin diye varsayilan ayarlar.
if ~exist('VIDEO_KAYDET', 'var'),   VIDEO_KAYDET = false;  end  % true: animasyonu .mp4 olarak kaydet
if ~exist('KAMERA_TAKIP', 'var'),   KAMERA_TAKIP = true;   end  % true: kamera calisan istasyonu izler
if ~exist('HATALI_ARABA', 'var'),   HATALI_ARABA = false;  end  % true: Robot 2'nin tabancasi ariza verir,
if ~exist('ATLANAN_KAYNAK', 'var'), ATLANAN_KAYNAK = 5;    end  %       kamera eksigi yakalar, araba RED
% NEDEN: Animasyon ve robot programlari 0.05 s (saniyede 20 kare) adimla uretilir;
% hareket akici gorunur ve hesap suresi makul kalir.
dt = 0.05;              % animasyon zaman adimi (s)

%% 1) FABRIKA PARAMETRELERI (birimler: metre)
% NEDEN: Hattin butun olculeri tek bir yapida (P) toplanir; bir olcu degisince
% her yer ayni degeri kullanir. Istasyonlar arasi mesafeler robotlarin
% birbirine carpmayacagi ve arabanin rahatca durabilecegi sekilde secildi.
P.konveyorZ   = 0.25;              % konveyor ust yuzey (kizak alt yuzeyi) yuksekligi
P.istasyonX   = [3 7 10];          % istasyonlarin x konumu
P.arabaGiris  = -3.0;              % arabanin hatta girdigi x
P.arabaCikis  = 15.0;              % arabanin hattan ciktigi x
P.bantHizi    = 1.5;               % konveyor hizi (m/s)
% Robot 1 kapiyi yukaridan kaldirdigi icin daha yuksek bir kaide uzerinde.
P.kaideZ      = [0.60 0.30 0.30];  % robot kaidesi yukseklikleri
% Robotlar hattin ayni tarafinda; boylece kamera tek bir yonden hepsini gorebilir.
% Robot 3 kamerasi icin geri cekilme payi olsun diye biraz daha uzakta.
P.tabanXY     = [3 -1.6; 7 -1.8; 10 -2.2];   % tum robotlar kameraya bakan (-y) tarafta
P.tabanYon    = [pi/2 pi/2 pi/2]; % robotun "on" yonu (z ekseni etrafinda)

% Robot tabanlarinin dunyadaki yeri ve yonu
for i = 1:3
    % Her robotun tabaninin dunyadaki konumu ve yonu (4x4 donusum matrisi).
    % Ayni robot modeli bu matrisle uc farkli yere yerlestirilir.
    Ttaban{i} = trvec2tform([P.tabanXY(i,:) P.kaideZ(i)]) * axang2tform([0 0 1 P.tabanYon(i)]); %#ok<SAGROW>
end
robotAdlari = {'Robot 1 - Kapı Montajı', 'Robot 2 - Punta Kaynak', 'Robot 3 - Kalite Kontrol'};

% Arac yonelimleri (aracin z ekseni = yaklasma yonu)
% NEDEN: Robota sadece NEREYE degil, araci HANGI YONE bakacak sekilde gidecegini de
% soylemeliyiz. Bu iki donusum sik kullanilan arac yonelimleri.
R_asagi = axang2tform([0 1 0  pi]);     % arac -Z yonune bakar (yukaridan tutma)
R_artiY = axang2tform([1 0 0 -pi/2]);   % arac +Y yonune bakar

% Araba yerel cerceve -> dunya (araba orijini konveyor ustunde, hat ortasinda)
% Arabanin konveyordeki konumunu (x) donusum matrisine ceviren kisayol.
arabaT = @(x) trvec2tform([x 0 P.konveyorZ]);

% Kapi: kendi cercevesinin orijini ust kenarinin ortasidir (dunya_4_kapi_profili.m)
% NEDEN: Kapinin uc farkli yerdeki konumu (rafta, robotun elinde, arabada)
% birbirine matrislerle baglanir. Boylece kapi her an dogru yerde cizilir.
[~, ~, kapiUstZ] = dunya_4_kapi_profili();
Tkapi_raf    = trvec2tform([3 -2.45 1.45]);            % raftaki kapi (dunya)
Tkapi_yedek  = trvec2tform([3 -2.65 1.45]);            % raftaki yedek kapi (dekor)
Taraba_kapi  = trvec2tform([0 -0.915 kapiUstZ]);       % takili kapi (araba cercevesinde)
Tkapi_arac   = trvec2tform([0 0 -0.05]) * R_asagi;     % tutucu, ust kenarin 5 cm altindan tutar
% Tersi: robotun aracina gore kapinin nerede oldugu.
Tarac_kapi   = inv(Tkapi_arac);

%% 2) ROBOT MODELI VE TERS KINEMATIK COZUCULERI
% Uc istasyonda da ayni robot tasarimi kullaniliyor; tek model yeterli.
[robot, dh] = robot_1_model();
% NEDEN: Iki ayri ters kinematik cozucu. 'sabit' olan her zaman verilen tahminden
% baslar ve ona yakin bir cozum bulur (robot ani ziplamasin). 'rastgele' olan
% takilirsa farkli noktalardan yeniden dener; yedek olarak kullanilir.
IK.sabit = inverseKinematics('RigidBodyTree', robot);
IK.sabit.SolverParameters.AllowRandomRestart = false;    % surekli (yakin) cozum icin
IK.rastgele = inverseKinematics('RigidBodyTree', robot);  % takilirsa rastgele yeniden baslar
IK.limit = zeros(6, 2);
% Eklem sinirlari; aciSar fonksiyonu esdeger acilari secerken bunlari kullanir.
for i = 1:6, IK.limit(i,:) = robot.Bodies{i}.Joint.PositionLimits; end

fprintf('=== Ters kinematik cozuluyor ===\n');
% Hazir (bekleme) pozu: robotun kendi cercevesinde, 55 cm ileride, araci asagi bakar
% Baslangic tahmini: ust kol dik (q2=90), on kol ileri, arac asagi (q5=-90)
% Hazir pozu: robotun isler arasinda bekledigi guvenli durus. Iyi bir baslangic
% tahmini vermek cozucunun dogru cozumu (dirsek yukari) bulmasini saglar.
qTahmin = deg2rad([0 90 0 0 -90 0]);
Thazir = trvec2tform([0.55 0 0.75]) * R_asagi;
for i = 1:3
    qHazir{i} = ikCoz(IK, eye(4), Thazir, qTahmin, sprintf('%s hazir pozu', robotAdlari{i})); %#ok<SAGROW>
end

% Kaynak torcu ve kamera kendi eksenleri etrafinda serbesttir: cozucu
% 30 derecelik adimlarla dener ve robotu en az hareket ettiren aciyi secer.
% NEDEN: Kaynak tabancasi ve kamera kendi ekseni etrafinda donse de is ayni kalir.
% Bu serbestligi kullanip 12 farkli aciyi deniyoruz ve robotu en az hareket
% ettireni seciyoruz; bilegin gereksiz yere donmesi (589 derece sorunu) boyle cozuldu.
rollSerbest = deg2rad(-180:30:150);
rollTutucu  = [0 pi];                % tutucu simetrik: 0 veya 180 derece

% --- Robot 1: kapi al-birak ---
% ROBOT 1 - kapi montaji. Tal: kapiyi raftan tutma pozu, Ttak: kapiyi govdeye
% takma pozu. Ikisi de 'kapinin olmasi gereken yer x tutucunun kapiya gore yeri'.
Tal  = Tkapi_raf * Tkapi_arac;                              % kapiyi tutma pozu
Ttak = arabaT(P.istasyonX(1)) * Taraba_kapi * Tkapi_arac;   % kapiyi govdeye takma pozu
[q1.al, T1.al] = ikCoz(IK, Ttaban{1}, Tal, qHazir{1}, 'R1 kapiyi tut', rollTutucu);
% Kapinin tutucuya gore konumu, tutucunun GERCEKTE secilen yonelimine gore
% hesaplanir (0 veya 180 derece). Takma pozu da buna gore bulunur; boylece
% kapi tasinirken ve takilirken hep dogru yonde kalir.
% NEDEN: Tutucu simetrik oldugu icin cozucu onu 0 ya da 180 derece donuk secebilir.
% Ilk surumde kapi robotun elinde ters duruyordu. Kapinin tutucuya gore yerini
% GERCEKTE secilen yonden hesaplayinca kapi hep dogru yonde kaliyor.
Tarac_kapi = T1.al \ Tkapi_raf;
Ttak = arabaT(P.istasyonX(1)) * Taraba_kapi / Tarac_kapi;
T1.onAl  = trvec2tform([0 0 0.20]) * T1.al;                 % 20 cm yukarisi
% Kaldirma yolu tutma pozundan baslayarak kucuk adimlarla cozulur; ust nokta
% bu yolun sonudur. Inis ayni yolun tersidir. Boylece bilek ters donemez.
% NEDEN: Kapiyi raftan dimdik yukari kaldirmak icin duz cizgi (MoveL) hareketi.
% Eklem uzayinda gitseydi kapi rafa surtunebilirdi. Inis ayni yolun tersi.
Y1.cik   = kartezyenYol(IK, Ttaban{1}, T1.al, T1.onAl, q1.al, 20);          % dik kalkis
q1.onAl  = Y1.cik(end,:);
Y1.in    = [flipud(Y1.cik(1:end-1,:)); q1.al];                               % dik inis
% Kapiyi takma pozu, ardindan 30 cm disaridan yaklasip yana dogru takma yolu.
[q1.tak, T1.tak] = ikCoz(IK, Ttaban{1}, Ttak, Y1.cik(end,:), 'R1 kapiyi tak');
T1.onTak = trvec2tform([0 -0.30 0]) * T1.tak;               % 30 cm disarisi
Y1.geri  = kartezyenYol(IK, Ttaban{1}, T1.tak, T1.onTak, q1.tak, 15);       % geri cekilme
q1.onTak = Y1.geri(end,:);
Y1.tak   = [flipud(Y1.geri(1:end-1,:)); q1.tak];                             % yandan takma

% --- Robot 2: Robot 1'in taktigi KAPIYI govdeye punta kaynakla sabitler ---
% Noktalar kapinin dis yuzeyinde (araba cercevesinde y = -0.93), kenarlar boyunca:
% on kenar (mentese tarafi) yukaridan asagi -> alt kenar -> arka kenar asagidan yukari
% ROBOT 2 - punta kaynak. NEDEN bu noktalar: kaynak, Robot 1'in taktigi KAPIYI
% sabitlemeli. Ilk surumde noktalar yanlis yerdeydi; kapinin on, alt ve arka
% kenari boyunca 8 noktaya tasindi (araba cercevesinde, metre).
kaynakYerel = [  0.48 -0.93 0.90 ;  0.50 -0.93 0.65 ;  0.48 -0.93 0.45 ;  0.18 -0.93 0.44 ;
                -0.15 -0.93 0.44 ; -0.48 -0.93 0.45 ; -0.48 -0.93 0.70 ; -0.48 -0.93 0.95 ];
nKaynak = size(kaynakYerel, 1);
% Her kaynak noktasi bir oncekine en yakin cozumden baslanir; robot noktadan
% noktaya kisa ve duzgun hareketlerle gider.
qOnceki = qHazir{2};
for k = 1:nKaynak
    % Tabanca kapiya 2 cm mesafede durur (gercek punta kaynaginda elektrot temasi gibi).
    pw = [P.istasyonX(2) 0 P.konveyorZ] + kaynakYerel(k,:) + [0 -0.02 0];  % 2 cm mesafe
    [q2.nokta{k}, Tn] = ikCoz(IK, Ttaban{2}, trvec2tform(pw) * R_artiY, qOnceki, ...
                              sprintf('R2 kaynak %d', k), rollSerbest);
    % Her noktaya 20 cm geriden duz cizgide yaklasip ayni yoldan geri cekilir;
    % boylece tabanca govdeye yandan carpmaz.
    Ton = trvec2tform([0 -0.20 0]) * Tn;                      % 20 cm geride yaklasma
    q2.on{k}  = ikCoz(IK, Ttaban{2}, Ton, q2.nokta{k}, sprintf('R2 kaynak %d yaklasma', k));
    Y2.gir{k} = kartezyenYol(IK, Ttaban{2}, Ton, Tn, q2.on{k}, 8);
    Y2.cik{k} = kartezyenYol(IK, Ttaban{2}, Tn, Ton, Y2.gir{k}(end,:), 6);
    qOnceki = q2.nokta{k};
end

% --- Robot 3: kamera taramasi (araba sol yan yuzeyi, 30 cm uzaktan) ---
% ROBOT 3 - kalite kontrol. Kamera kapinin onunde iki sira halinde (alt ve ust)
% yilan seklinde bir tarama yapar.
xTar = linspace(P.istasyonX(3) - 0.6, P.istasyonX(3) + 0.6, 6);
tarama = [ [xTar(:)          repmat(-1.2, 6, 1) repmat(0.85, 6, 1)] ;
           [flipud(xTar(:))  repmat(-1.2, 6, 1) repmat(1.25, 6, 1)] ];
[q3.bas, T3bas] = ikCoz(IK, Ttaban{3}, trvec2tform(tarama(1,:)) * R_artiY, qHazir{3}, ...
                        'R3 tarama baslangic', rollSerbest);
% Tarama boyunca kameranin bakis yonu sabit kalsin; sadece konumu degissin.
Rkam = T3bas(1:3, 1:3);                                      % tarama boyunca kamera yonu sabit
Tonceki = T3bas;  qOnceki = q3.bas;
for j = 2:size(tarama, 1)
    Tj = [Rkam tarama(j,:)'; 0 0 0 1];
    Y3{j} = kartezyenYol(IK, Ttaban{3}, Tonceki, Tj, qOnceki, 10); %#ok<SAGROW>
    Tonceki = Tj;  qOnceki = Y3{j}(end,:);
end
% Genel fotograf pozu: kapinin 0.75 m onunden, tum kapiyi tek karede gorecek sekilde
% NEDEN: Kalite analizi tek bir fotograftan yapilir. Kamera 0.75 m geri cekilir
% ki butun kapi ve 8 kaynak noktasi ayni karede gorunsun.
Tfoto = trvec2tform([P.istasyonX(3) -1.68 P.konveyorZ + 0.85]) * R_artiY;
q3.foto = ikCoz(IK, Ttaban{3}, Tfoto, Y3{end}(end,:), 'R3 genel fotograf', rollSerbest);
fprintf('  Kartezyen (duz cizgi) yollar hazir.\n');

%% 3) ZAMAN CIZELGESI (her satir bir animasyon karesi)
% NEDEN: Butun hattin hareketini tek bir tabloda tutuyoruz: her satir bir an
% (animasyon karesi), sutunlar uc robotun 18 eklem acisi, araba konumu, kapi
% durumu, kaynak, kamera, tutucu ve hat fazi. Sahne oynatici sadece bu tabloyu okur.
C.q = {1:6, 7:12, 13:18};
C.x = 19; C.kapi = 20; C.kaynak = 21; C.kamera = 22; C.tutucu = 23; C.faz = 24;
% Ekranda o an ne yapildigini yazan faz aciklamalari.
fazAdlari = { 'Araba montaj hattına giriyor', ...
              'İstasyon 1: Robot 1 kapıyı raftan alıyor', ...
              'İstasyon 1: Robot 1 kapıyı gövdeye takıyor', ...
              'Araba İstasyon 2''ye ilerliyor', ...
              'İstasyon 2: Robot 2 kapıyı punta kaynakla sabitliyor', ...
              'Araba İstasyon 3''e ilerliyor', ...
              'İstasyon 3: Robot 3 kalite kontrol taraması yapıyor', ...
              'Kontrol başarılı - araba hattan çıkıyor' };

% s: hattin 'su anki durumu'. Yardimci fonksiyonlar bu durumu degistirip
% her adimi tabloya yeni bir satir olarak ekler.
s = zeros(1, 24);
s(C.q{1}) = qHazir{1}; s(C.q{2}) = qHazir{2}; s(C.q{3}) = qHazir{3};
s(C.x) = P.arabaGiris; s(C.kapi) = 0; s(C.tutucu) = 1; s(C.faz) = 1;
T = zeros(0, 24);
% Bantin bir mesafeyi kac karede alacagi: mesafe / bant hizi / dt.
nBant = @(x1, x2) max(2, round(abs(x2 - x1) / P.bantHizi / dt));

% Asagida hat sirasiyla adim adim kurulur; her satir bir hareketi ya da beklemeyi
% tabloya ekler. Sira gercek bir montaj hattindaki is sirasiyla aynidir.
% Faz 1 - araba Istasyon 1'e gelir
T = bekleEkle(T, s, 10);
[T, s] = hareketEkle(T, s, C.x, P.istasyonX(1), nBant(P.arabaGiris, P.istasyonX(1)));

% Faz 2-3 - kapi montaji
s(C.faz) = 2;
[T, s] = hareketEkle(T, s, C.q{1}, q1.onAl, 30);
[T, s] = yolEkle(T, s, C.q{1}, Y1.in);
% Tutucu kapanir ve kapi artik robotun elindedir (kapi = 1).
[T, s] = hareketEkle(T, s, C.tutucu, 0, 8);          % tutucu kapanir
s(C.kapi) = 1;                                         % kapi artik tutucuda
[T, s] = yolEkle(T, s, C.q{1}, Y1.cik);
s(C.faz) = 3;
[T, s] = hareketEkle(T, s, C.q{1}, q1.onTak, 40);
[T, s] = yolEkle(T, s, C.q{1}, Y1.tak);
% Kapi takildi: artik robotla degil arabayla birlikte hareket eder.
s(C.kapi) = 2;                                         % kapi govdeye takildi
[T, s] = hareketEkle(T, s, C.tutucu, 1, 8);          % tutucu acilir
[T, s] = yolEkle(T, s, C.q{1}, Y1.geri);
% Robot hazir pozuna doner; aciSar en kisa yoldan donmesini saglar.
[T, s] = hareketEkle(T, s, C.q{1}, aciSar(qHazir{1}, s(C.q{1}), IK.limit), 30);

% Faz 4 - Istasyon 2'ye
s(C.faz) = 4;
[T, s] = hareketEkle(T, s, C.x, P.istasyonX(2), nBant(P.istasyonX(1), P.istasyonX(2)));

% Faz 5 - punta kaynak
s(C.faz) = 5;
for k = 1:nKaynak
    n = 12; if k == 1, n = 30; end
    [T, s] = hareketEkle(T, s, C.q{2}, q2.on{k}, n);
    [T, s] = yolEkle(T, s, C.q{2}, Y2.gir{k});
    % NEDEN: Kalite kontrolun gercekten calistigini gostermek icin bir ariza senaryosu.
    % Robot hareketi ayni ama tabancadan akim gecmez, o noktada kaynak olusmaz.
    % Kamera bunu yakalayip arabaya RED vermelidir.
    if HATALI_ARABA && k == ATLANAN_KAYNAK
        T = bekleEkle(T, s, 8);                  % tabanca ariza: akim yok, kaynak olusmaz
    else
        s(C.kaynak) = k;  T = bekleEkle(T, s, 8);  s(C.kaynak) = 0;
    end
    [T, s] = yolEkle(T, s, C.q{2}, Y2.cik{k});
end
[T, s] = hareketEkle(T, s, C.q{2}, aciSar(qHazir{2}, s(C.q{2}), IK.limit), 30);

% Faz 6 - Istasyon 3'e
s(C.faz) = 6;
[T, s] = hareketEkle(T, s, C.x, P.istasyonX(3), nBant(P.istasyonX(2), P.istasyonX(3)));

% Faz 7 - kalite kontrol taramasi
s(C.faz) = 7;
[T, s] = hareketEkle(T, s, C.q{3}, q3.bas, 30);
% Kamera acik: tarama sirasinda sag alttaki panel canli goruntu gosterir.
s(C.kamera) = 1;
for j = 2:numel(Y3)
    [T, s] = yolEkle(T, s, C.q{3}, Y3{j});
end
[T, s] = hareketEkle(T, s, C.q{3}, q3.foto, 25);      % geri cekil: genel fotograf pozu
% kamera = 2: fotograf cekilir ve goruntu isleme yapilir; robot 1 s bekler.
s(C.kamera) = 2;  T = bekleEkle(T, s, 20);              % fotograf + goruntu isleme
s(C.kamera) = 0;
[T, s] = hareketEkle(T, s, C.q{3}, aciSar(qHazir{3}, s(C.q{3}), IK.limit), 30);

% Faz 8 - cikis
s(C.faz) = 8;
T = bekleEkle(T, s, 10);
[T, s] = hareketEkle(T, s, C.x, P.arabaCikis, nBant(P.istasyonX(3), P.arabaCikis));
T = bekleEkle(T, s, 10);
% Tablo hazir: toplam kare sayisi ve sure (cevrim suresi).
nKare = size(T, 1);
fprintf('Zaman cizelgesi hazir: %d kare (%.1f s)\n', nKare, nKare * dt);

%% 4) SAHNE VE ANIMASYON (dunya_6_sahne_oynat.m)
% Ayni oynatici Adim 2'de Simulink sonuclari icin de kullanilir.
% NEDEN: Sahneyi cizmek icin gereken her seyi tek bir yapida topluyoruz.
% Ayni oynatici Adim 2'de Simulink sonuclari icin de kullanildigindan
% sahne bilgisi dosyaya da kaydedilir.
sahne.P = P;  sahne.Ttaban = Ttaban;  sahne.C = C;  sahne.dt = dt;
sahne.kaynakYerel = kaynakYerel;  sahne.fazAdlari = fazAdlari;  sahne.robotAdlari = robotAdlari;
sahne.Tkapi_raf = Tkapi_raf;  sahne.Tkapi_yedek = Tkapi_yedek;
sahne.Taraba_kapi = Taraba_kapi;  sahne.Tarac_kapi = Tarac_kapi;
ayar.video = VIDEO_KAYDET;  ayar.kamera = KAMERA_TAKIP;
if HATALI_ARABA, ayar.videoAdi = 'fabrika_adim1_hatali.mp4'; else, ayar.videoAdi = 'fabrika_adim1.mp4'; end
ayar.altBaslik = 'DİJİTAL İKİZ (KİNEMATİK)';
dunya_6_sahne_oynat(sahne, T, ayar);

%% 5) KAYIT VE RAPOR GRAFIKLERI
% NEDEN: Bu hareket plani Adim 2'de Simulink'e referans olacak. Robotlarin eklem
% acilarini ve olaylari (kapi, kaynak, kamera) dosyaya kaydediyoruz.
kayit.t       = (0:nKare-1)' * dt;
kayit.q       = {T(:, C.q{1}), T(:, C.q{2}), T(:, C.q{3})};   % eklem acilari (rad)
kayit.xAraba  = T(:, C.x);
kayit.kapi    = T(:, C.kapi);
kayit.kaynak  = T(:, C.kaynak);
kayit.kamera  = T(:, C.kamera);
kayit.tutucu  = T(:, C.tutucu);
kayit.faz     = T(:, C.faz);
kayit.fazAdlari = fazAdlari;
save('fabrika_adim1_kayit.mat', 'kayit', 'P', 'Ttaban', 'sahne');
fprintf('Eklem yorungeleri kaydedildi: fabrika_adim1_kayit.mat\n');

% Rapor grafigi: uc robotun eklem acilari ve arabanin konumu zamana gore.
figure('Name', 'Eklem açıları', 'Color', 'w', 'Position', [80 80 1100 800]);
for i = 1:3
    subplot(4, 1, i);
    plot(kayit.t, rad2deg(kayit.q{i}), 'LineWidth', 1.2); grid on;
    ylabel('Açı (°)'); title(robotAdlari{i});
    if i == 1, legend('q1','q2','q3','q4','q5','q6', 'Location', 'eastoutside'); end
end
subplot(4, 1, 4);
plot(kayit.t, kayit.xAraba, 'k', 'LineWidth', 1.5); grid on;
xlabel('Zaman (s)'); ylabel('x (m)'); title('Arabanın konveyör üzerindeki konumu');

%% ========================= YARDIMCI FONKSIYONLAR =========================
function [q, Tsecilen] = ikCoz(IK, Ttaban, Tdunya, qBas, etiket, rollAdaylari)
% Dunya cercevesindeki hedefi robot cercevesine cevirip IK cozer.
% rollAdaylari: aracin kendi z ekseni etrafinda denenecek acilar (rad).
% Gecerli cozumler arasindan bir onceki poza (qBas) EN YAKIN olani secilir;
% boylece robot bilegini gereksiz yere cevirmez.
% NEDEN: Ters kinematigin birden cok cozumu olabilir. Robot bir pozdan digerine
% ziplamasin diye gecerli cozumler arasindan bir oncekine EN YAKIN olani seciyoruz.
% Hedef dunya cercevesinde verilir, robotun taban cercevesine cevrilir.
if nargin < 6, rollAdaylari = 0; end
w = [1 1 1 1 1 1];                       % [yonelim x3, konum x3] agirliklari
ikSabit = IK.sabit;  ikRastgele = IK.rastgele;
q = qBas;  Tsecilen = Tdunya;  enIyiHata = inf;  enIyiMesafe = inf;
% Her arac donme acisi icin IK coz; hatasi kucuk ve onceki poza en yakin olani tut.
for r = rollAdaylari
    Tc = Tdunya * axang2tform([0 0 1 r]);
    [qc, b] = ikSabit('arac', Ttaban \ Tc, w, qBas);
    qc = aciSar(qc, qBas, IK.limit);
    if b.PoseErrorNorm < 1e-3 && norm(qc - qBas) < enIyiMesafe
        q = qc;  Tsecilen = Tc;  enIyiHata = b.PoseErrorNorm;  enIyiMesafe = norm(qc - qBas);
    end
end
% Hicbir aday tutmadiysa rastgele baslangicli cozucuyle 8 kez daha dene.
if isinf(enIyiHata)
    % Hicbiri tutmadiysa rastgele yeniden baslatmali cozucuyle dene
    for deneme = 1:8
        [qc, b] = ikRastgele('arac', Ttaban \ Tdunya, w, qBas);
        qc = aciSar(qc, qBas, IK.limit);
        if b.PoseErrorNorm < enIyiHata
            q = qc;  Tsecilen = Tdunya;  enIyiHata = b.PoseErrorNorm;
        end
    end
end
% Hedefe 1 mm'den uzak kalindiysa uyar; boylece erisim sorunlari hemen fark edilir
% (rafin 15 cm yaklastirilmasi bu uyarilar sayesinde bulundu).
if enIyiHata > 1e-3
    warning('IK: "%s" hedefine tam ulasilamadi (hata = %.4f).', etiket, enIyiHata);
else
    fprintf('  IK tamam: %-32s hata = %.1e   eklem degisimi = %5.1f derece\n', ...
            etiket, enIyiHata, rad2deg(norm(q - qBas)));
end
end

function Q = kartezyenYol(IK, Ttaban, T1, T2, qBas, n)
% Aracin ucunu T1'den T2'ye DUZ CIZGI uzerinde goturur (MoveL).
% Yol n parcaya bolunur, her parcada IK bir oncekinden baslatilarak cozulur.
ikSabit = IK.sabit;
w = [1 1 1 1 1 1];
% NEDEN: Kapiya girmek, kaynak noktasina yaklasmak gibi hassas islerde uc noktasi
% duz cizgide gitmeli (MoveL). Yolu n parcaya bolup her parcayi bir onceki
% cozumden baslatarak cozuyoruz. 3a^2 - 2a^3: yumusak kalkis ve durus.
a = (1:n) / n;  a = 3*a.^2 - 2*a.^3;            % yumusak hizlanma / yavaslama
Tyol = transformtraj(T1, T2, [0 1], a);
Q = zeros(n, 6);  qOnce = qBas;  maksHata = 0;
for k = 1:n
    [qk, b] = ikSabit('arac', Ttaban \ Tyol(:,:,k), w, qOnce);
    qk = aciSar(qk, qOnce, IK.limit);
    Q(k,:) = qk;  qOnce = qk;
    maksHata = max(maksHata, b.PoseErrorNorm);
end
if maksHata > 1e-3
    warning('Kartezyen yol: hedefe tam ulasilamadi (maks. hata = %.4f).', maksHata);
end
end

function q = aciSar(q, qOnceki, limit)
% Ayni pozu veren esdeger acilar (q + k*360 derece) arasindan, eklem
% sinirlari icinde kalan ve bir onceki aciya EN YAKIN olani secer.
% NEDEN: Bir eklemi 30 derece ya da 390 derece dondurmek ayni pozu verir. Cozucu
% bazen uzak olani verir ve robot bos yere tam tur atar. Esdeger acilar
% arasindan sinirlar icinde kalan ve bir onceki aciya en yakin olani seciyoruz.
for j = 1:numel(q)
    adaylar = q(j) + 2*pi*(-2:2);
    gecerli = adaylar(adaylar >= limit(j,1) & adaylar <= limit(j,2));
    if ~isempty(gecerli)
        [~, m] = min(abs(gecerli - qOnceki(j)));
        q(j) = gecerli(m);
    end
end
end

function [T, s] = hareketEkle(T, s, kol, hedef, n)
% s(kol) degerlerini n karede yumusak (3t^2-2t^3) gecisle hedefe goturur.
% MoveJ: secilen degerleri (eklem acilari, araba konumu, tutucu) n karede
% 3t^2 - 2t^3 egrisiyle hedefe goturur; basta ve sonda hiz sifir.
bas = s(kol);
for k = 1:n
    a = k / n;  a = 3*a^2 - 2*a^3;
    s(kol) = bas + a * (hedef - bas);
    T(end+1, :) = s; %#ok<AGROW>
end
end

function [T, s] = yolEkle(T, s, kol, Q)
% Onceden hesaplanmis eklem yolunu (her satir bir kare) cizelgeye ekler.
% Daha once hesaplanmis duz cizgi yolunu (MoveL) kare kare tabloya ekler.
for k = 1:size(Q, 1)
    s(kol) = Q(k,:);
    T(end+1, :) = s; %#ok<AGROW>
end
end

function T = bekleEkle(T, s, n)
% Hicbir sey degismeden n kare bekleme (kaynak yaparken, fotograf cekerken).
T = [T; repmat(s, n, 1)];
end
