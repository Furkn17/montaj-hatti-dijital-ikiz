%% FABRIKA ADIM 1 - Otomobil montaj hatti dijital ikizi (dunya + 3 robot + ters kinematik)
% -------------------------------------------------------------------------
% Bu script:
%   1) Fabrika dunyasini kurar: epoksi zemin, kizakli konveyor, SUV govdesi,
%      kapi rafi, guvenlik citli 3 robot hucresi, kontrol dolaplari ve
%      isik kuleleri (fabrika_ortam_olustur.m, araba_olustur.m).
%   2) Kendi tasarladigimiz 6 eksenli robotu (robot_olustur.m) detayli
%      3B govdesiyle (robot_gorsel_olustur.m) 3 kez kullanir:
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
clearvars -except VIDEO_KAYDET KAMERA_TAKIP HATALI_ARABA ATLANAN_KAYNAK
clc; close all;

if ~exist('VIDEO_KAYDET', 'var'),   VIDEO_KAYDET = false;  end  % true: animasyonu .mp4 olarak kaydet
if ~exist('KAMERA_TAKIP', 'var'),   KAMERA_TAKIP = true;   end  % true: kamera calisan istasyonu izler
if ~exist('HATALI_ARABA', 'var'),   HATALI_ARABA = false;  end  % true: Robot 2'nin tabancasi ariza verir,
if ~exist('ATLANAN_KAYNAK', 'var'), ATLANAN_KAYNAK = 5;    end  %       kamera eksigi yakalar, araba RED
dt = 0.05;              % animasyon zaman adimi (s)

%% 1) FABRIKA PARAMETRELERI (birimler: metre)
P.konveyorZ   = 0.25;              % konveyor ust yuzey (kizak alt yuzeyi) yuksekligi
P.istasyonX   = [3 7 10];          % istasyonlarin x konumu
P.arabaGiris  = -3.0;              % arabanin hatta girdigi x
P.arabaCikis  = 15.0;              % arabanin hattan ciktigi x
P.bantHizi    = 1.5;               % konveyor hizi (m/s)
P.kaideZ      = [0.60 0.30 0.30];  % robot kaidesi yukseklikleri
P.tabanXY     = [3 -1.6; 7 -1.8; 10 -2.2];   % tum robotlar kameraya bakan (-y) tarafta
P.tabanYon    = [pi/2 pi/2 pi/2]; % robotun "on" yonu (z ekseni etrafinda)

% Robot tabanlarinin dunyadaki yeri ve yonu
for i = 1:3
    Ttaban{i} = trvec2tform([P.tabanXY(i,:) P.kaideZ(i)]) * axang2tform([0 0 1 P.tabanYon(i)]); %#ok<SAGROW>
end
robotAdlari = {'Robot 1 - Kapı Montajı', 'Robot 2 - Punta Kaynak', 'Robot 3 - Kalite Kontrol'};

% Arac yonelimleri (aracin z ekseni = yaklasma yonu)
R_asagi = axang2tform([0 1 0  pi]);     % arac -Z yonune bakar (yukaridan tutma)
R_eksiY = axang2tform([1 0 0  pi/2]);   % arac -Y yonune bakar
R_artiY = axang2tform([1 0 0 -pi/2]);   % arac +Y yonune bakar

% Araba yerel cerceve -> dunya (araba orijini konveyor ustunde, hat ortasinda)
arabaT = @(x) trvec2tform([x 0 P.konveyorZ]);

% Kapi: kendi cercevesinin orijini ust kenarinin ortasidir (kapi_profili.m)
[~, ~, kapiUstZ] = kapi_profili();
Tkapi_raf    = trvec2tform([3 -2.45 1.45]);            % raftaki kapi (dunya)
Tkapi_yedek  = trvec2tform([3 -2.65 1.45]);            % raftaki yedek kapi (dekor)
Taraba_kapi  = trvec2tform([0 -0.915 kapiUstZ]);       % takili kapi (araba cercevesinde)
Tkapi_arac   = trvec2tform([0 0 -0.05]) * R_asagi;     % tutucu, ust kenarin 5 cm altindan tutar
Tarac_kapi   = inv(Tkapi_arac);

%% 2) ROBOT MODELI VE TERS KINEMATIK COZUCULERI
[robot, dh] = robot_olustur();
IK.sabit = inverseKinematics('RigidBodyTree', robot);
IK.sabit.SolverParameters.AllowRandomRestart = false;    % surekli (yakin) cozum icin
IK.rastgele = inverseKinematics('RigidBodyTree', robot);  % takilirsa rastgele yeniden baslar
IK.limit = zeros(6, 2);
for i = 1:6, IK.limit(i,:) = robot.Bodies{i}.Joint.PositionLimits; end
q0 = homeConfiguration(robot);

fprintf('=== Ters kinematik cozuluyor ===\n');
% Hazir (bekleme) pozu: robotun kendi cercevesinde, 55 cm ileride, araci asagi bakar
% Baslangic tahmini: ust kol dik (q2=90), on kol ileri, arac asagi (q5=-90)
qTahmin = deg2rad([0 90 0 0 -90 0]);
Thazir = trvec2tform([0.55 0 0.75]) * R_asagi;
for i = 1:3
    qHazir{i} = ikCoz(IK, eye(4), Thazir, qTahmin, sprintf('%s hazir pozu', robotAdlari{i})); %#ok<SAGROW>
end

% Kaynak torcu ve kamera kendi eksenleri etrafinda serbesttir: cozucu
% 30 derecelik adimlarla dener ve robotu en az hareket ettiren aciyi secer.
rollSerbest = deg2rad(-180:30:150);
rollTutucu  = [0 pi];                % tutucu simetrik: 0 veya 180 derece

% --- Robot 1: kapi al-birak ---
Tal  = Tkapi_raf * Tkapi_arac;                              % kapiyi tutma pozu
Ttak = arabaT(P.istasyonX(1)) * Taraba_kapi * Tkapi_arac;   % kapiyi govdeye takma pozu
[q1.al, T1.al] = ikCoz(IK, Ttaban{1}, Tal, qHazir{1}, 'R1 kapiyi tut', rollTutucu);
% Kapinin tutucuya gore konumu, tutucunun GERCEKTE secilen yonelimine gore
% hesaplanir (0 veya 180 derece). Takma pozu da buna gore bulunur; boylece
% kapi tasinirken ve takilirken hep dogru yonde kalir.
Tarac_kapi = T1.al \ Tkapi_raf;
Ttak = arabaT(P.istasyonX(1)) * Taraba_kapi / Tarac_kapi;
T1.onAl  = trvec2tform([0 0 0.20]) * T1.al;                 % 20 cm yukarisi
% Kaldirma yolu tutma pozundan baslayarak kucuk adimlarla cozulur; ust nokta
% bu yolun sonudur. Inis ayni yolun tersidir. Boylece bilek ters donemez.
Y1.cik   = kartezyenYol(IK, Ttaban{1}, T1.al, T1.onAl, q1.al, 20);          % dik kalkis
q1.onAl  = Y1.cik(end,:);
Y1.in    = [flipud(Y1.cik(1:end-1,:)); q1.al];                               % dik inis
[q1.tak, T1.tak] = ikCoz(IK, Ttaban{1}, Ttak, Y1.cik(end,:), 'R1 kapiyi tak');
T1.onTak = trvec2tform([0 -0.30 0]) * T1.tak;               % 30 cm disarisi
Y1.geri  = kartezyenYol(IK, Ttaban{1}, T1.tak, T1.onTak, q1.tak, 15);       % geri cekilme
q1.onTak = Y1.geri(end,:);
Y1.tak   = [flipud(Y1.geri(1:end-1,:)); q1.tak];                             % yandan takma

% --- Robot 2: Robot 1'in taktigi KAPIYI govdeye punta kaynakla sabitler ---
% Noktalar kapinin dis yuzeyinde (araba cercevesinde y = -0.93), kenarlar boyunca:
% on kenar (mentese tarafi) yukaridan asagi -> alt kenar -> arka kenar asagidan yukari
kaynakYerel = [  0.48 -0.93 0.90 ;  0.50 -0.93 0.65 ;  0.48 -0.93 0.45 ;  0.18 -0.93 0.44 ;
                -0.15 -0.93 0.44 ; -0.48 -0.93 0.45 ; -0.48 -0.93 0.70 ; -0.48 -0.93 0.95 ];
nKaynak = size(kaynakYerel, 1);
qOnceki = qHazir{2};
for k = 1:nKaynak
    pw = [P.istasyonX(2) 0 P.konveyorZ] + kaynakYerel(k,:) + [0 -0.02 0];  % 2 cm mesafe
    [q2.nokta{k}, Tn] = ikCoz(IK, Ttaban{2}, trvec2tform(pw) * R_artiY, qOnceki, ...
                              sprintf('R2 kaynak %d', k), rollSerbest);
    Ton = trvec2tform([0 -0.20 0]) * Tn;                      % 20 cm geride yaklasma
    q2.on{k}  = ikCoz(IK, Ttaban{2}, Ton, q2.nokta{k}, sprintf('R2 kaynak %d yaklasma', k));
    Y2.gir{k} = kartezyenYol(IK, Ttaban{2}, Ton, Tn, q2.on{k}, 8);
    Y2.cik{k} = kartezyenYol(IK, Ttaban{2}, Tn, Ton, Y2.gir{k}(end,:), 6);
    qOnceki = q2.nokta{k};
end

% --- Robot 3: kamera taramasi (araba sol yan yuzeyi, 30 cm uzaktan) ---
xTar = linspace(P.istasyonX(3) - 0.6, P.istasyonX(3) + 0.6, 6);
tarama = [ [xTar(:)          repmat(-1.2, 6, 1) repmat(0.85, 6, 1)] ;
           [flipud(xTar(:))  repmat(-1.2, 6, 1) repmat(1.25, 6, 1)] ];
[q3.bas, T3bas] = ikCoz(IK, Ttaban{3}, trvec2tform(tarama(1,:)) * R_artiY, qHazir{3}, ...
                        'R3 tarama baslangic', rollSerbest);
Rkam = T3bas(1:3, 1:3);                                      % tarama boyunca kamera yonu sabit
Tonceki = T3bas;  qOnceki = q3.bas;
for j = 2:size(tarama, 1)
    Tj = [Rkam tarama(j,:)'; 0 0 0 1];
    Y3{j} = kartezyenYol(IK, Ttaban{3}, Tonceki, Tj, qOnceki, 10); %#ok<SAGROW>
    Tonceki = Tj;  qOnceki = Y3{j}(end,:);
end
% Genel fotograf pozu: kapinin 0.75 m onunden, tum kapiyi tek karede gorecek sekilde
Tfoto = trvec2tform([P.istasyonX(3) -1.68 P.konveyorZ + 0.85]) * R_artiY;
q3.foto = ikCoz(IK, Ttaban{3}, Tfoto, Y3{end}(end,:), 'R3 genel fotograf', rollSerbest);
fprintf('  Kartezyen (duz cizgi) yollar hazir.\n');

%% 3) ZAMAN CIZELGESI (her satir bir animasyon karesi)
C.q = {1:6, 7:12, 13:18};
C.x = 19; C.kapi = 20; C.kaynak = 21; C.kamera = 22; C.tutucu = 23; C.faz = 24;
fazAdlari = { 'Araba montaj hattına giriyor', ...
              'İstasyon 1: Robot 1 kapıyı raftan alıyor', ...
              'İstasyon 1: Robot 1 kapıyı gövdeye takıyor', ...
              'Araba İstasyon 2''ye ilerliyor', ...
              'İstasyon 2: Robot 2 kapıyı punta kaynakla sabitliyor', ...
              'Araba İstasyon 3''e ilerliyor', ...
              'İstasyon 3: Robot 3 kalite kontrol taraması yapıyor', ...
              'Kontrol başarılı - araba hattan çıkıyor' };

s = zeros(1, 24);
s(C.q{1}) = qHazir{1}; s(C.q{2}) = qHazir{2}; s(C.q{3}) = qHazir{3};
s(C.x) = P.arabaGiris; s(C.kapi) = 0; s(C.tutucu) = 1; s(C.faz) = 1;
T = zeros(0, 24);
nBant = @(x1, x2) max(2, round(abs(x2 - x1) / P.bantHizi / dt));

% Faz 1 - araba Istasyon 1'e gelir
T = bekleEkle(T, s, 10);
[T, s] = hareketEkle(T, s, C.x, P.istasyonX(1), nBant(P.arabaGiris, P.istasyonX(1)));

% Faz 2-3 - kapi montaji
s(C.faz) = 2;
[T, s] = hareketEkle(T, s, C.q{1}, q1.onAl, 30);
[T, s] = yolEkle(T, s, C.q{1}, Y1.in);
[T, s] = hareketEkle(T, s, C.tutucu, 0, 8);          % tutucu kapanir
s(C.kapi) = 1;                                         % kapi artik tutucuda
[T, s] = yolEkle(T, s, C.q{1}, Y1.cik);
s(C.faz) = 3;
[T, s] = hareketEkle(T, s, C.q{1}, q1.onTak, 40);
[T, s] = yolEkle(T, s, C.q{1}, Y1.tak);
s(C.kapi) = 2;                                         % kapi govdeye takildi
[T, s] = hareketEkle(T, s, C.tutucu, 1, 8);          % tutucu acilir
[T, s] = yolEkle(T, s, C.q{1}, Y1.geri);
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
s(C.kamera) = 1;
for j = 2:numel(Y3)
    [T, s] = yolEkle(T, s, C.q{3}, Y3{j});
end
[T, s] = hareketEkle(T, s, C.q{3}, q3.foto, 25);      % geri cekil: genel fotograf pozu
s(C.kamera) = 2;  T = bekleEkle(T, s, 20);              % fotograf + goruntu isleme
s(C.kamera) = 0;
[T, s] = hareketEkle(T, s, C.q{3}, aciSar(qHazir{3}, s(C.q{3}), IK.limit), 30);

% Faz 8 - cikis
s(C.faz) = 8;
T = bekleEkle(T, s, 10);
[T, s] = hareketEkle(T, s, C.x, P.arabaCikis, nBant(P.istasyonX(3), P.arabaCikis));
T = bekleEkle(T, s, 10);
nKare = size(T, 1);
fprintf('Zaman cizelgesi hazir: %d kare (%.1f s)\n', nKare, nKare * dt);

%% 4) SAHNE VE ANIMASYON (fabrika_sahne_oynat.m)
% Ayni oynatici Adim 2'de Simulink sonuclari icin de kullanilir.
sahne.P = P;  sahne.Ttaban = Ttaban;  sahne.C = C;  sahne.dt = dt;
sahne.kaynakYerel = kaynakYerel;  sahne.fazAdlari = fazAdlari;  sahne.robotAdlari = robotAdlari;
sahne.Tkapi_raf = Tkapi_raf;  sahne.Tkapi_yedek = Tkapi_yedek;
sahne.Taraba_kapi = Taraba_kapi;  sahne.Tarac_kapi = Tarac_kapi;
ayar.video = VIDEO_KAYDET;  ayar.kamera = KAMERA_TAKIP;
if HATALI_ARABA, ayar.videoAdi = 'fabrika_adim1_hatali.mp4'; else, ayar.videoAdi = 'fabrika_adim1.mp4'; end
ayar.altBaslik = 'DİJİTAL İKİZ (KİNEMATİK)';
fabrika_sahne_oynat(sahne, T, ayar);

%% 5) KAYIT VE RAPOR GRAFIKLERI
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
if nargin < 6, rollAdaylari = 0; end
w = [1 1 1 1 1 1];                       % [yonelim x3, konum x3] agirliklari
ikSabit = IK.sabit;  ikRastgele = IK.rastgele;
q = qBas;  Tsecilen = Tdunya;  enIyiHata = inf;  enIyiMesafe = inf;
for r = rollAdaylari
    Tc = Tdunya * axang2tform([0 0 1 r]);
    [qc, b] = ikSabit('arac', Ttaban \ Tc, w, qBas);
    qc = aciSar(qc, qBas, IK.limit);
    if b.PoseErrorNorm < 1e-3 && norm(qc - qBas) < enIyiMesafe
        q = qc;  Tsecilen = Tc;  enIyiHata = b.PoseErrorNorm;  enIyiMesafe = norm(qc - qBas);
    end
end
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
bas = s(kol);
for k = 1:n
    a = k / n;  a = 3*a^2 - 2*a^3;
    s(kol) = bas + a * (hedef - bas);
    T(end+1, :) = s; %#ok<AGROW>
end
end

function [T, s] = yolEkle(T, s, kol, Q)
% Onceden hesaplanmis eklem yolunu (her satir bir kare) cizelgeye ekler.
for k = 1:size(Q, 1)
    s(kol) = Q(k,:);
    T(end+1, :) = s; %#ok<AGROW>
end
end

function T = bekleEkle(T, s, n)
T = [T; repmat(s, n, 1)];
end

function v = acikKapali(b)
if b, v = 'on'; else, v = 'off'; end
end
