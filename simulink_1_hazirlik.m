% ==========================================================================
% DOSYA    : simulink_1_hazirlik.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (1/6)
% GOREVI   : Simulink modelinin okudugu degiskenleri hazirlar: robot programlari, konveyor,
%            guvenlik senaryosu, tork sinirlari ve simulasyon ayarlari.
% KULLANAN : simulink_3_calistir, PROJE_CALISTIR (SECIM 6)
% ==========================================================================
%% ADIM 2 - HAZIRLIK: Simulink modelinin kullanacagi degiskenler
% Adim 1'de planlanan hareketleri her robot icin bir "robot programina"
% cevirir. Simulink'te robot, Stateflow "basla" dedigi anda bu programi
% oynatir; kontrolcu de programdaki referansi takip etmeye calisir.
%
% Program matrisi sutunlari (her satir 0.05 s):
%   1      : program zamani (s)
%   2-7    : referans eklem acilari q_ref (rad)
%   8-13   : referans hizlar  qd_ref (rad/s)
%   14-19  : referans ivmeler qdd_ref (rad/s^2)
%   20     : yuk (1 = robot kapiyi tasiyor)
%   21     : olay (Robot 2: kaynak no, Robot 3: kamera acik)
%   22     : tutucu acikligi (1 acik, 0 kapali)

% NEDEN: Simulink robotlarin NEREYE gidecegini bilmek zorunda. Bu bilgi Adim 1'in
% ters kinematik cozumunden gelir; o dosya yoksa devam etmenin anlami yok.
if ~isfile('fabrika_adim1_kayit.mat')
    error('Once kinematik_1_hat_plani calistirilmali (fabrika_adim1_kayit.mat bulunamadi).');
end
load('fabrika_adim1_kayit.mat');
% Eski bir surumle kaydedilmis dosyada sahne bilgisi yoksa acik bir uyari veriyoruz.
if ~exist('sahne', 'var')
    error('fabrika_adim1_kayit.mat eski surum: kinematik_1_hat_plani dosyasini bir kez daha calistir.');
end

% Adim 1'in zaman adimi (0.05 s); program tablosu da ayni adimla olusturulur.
dtp = kayit.t(2) - kayit.t(1);
% Her robot hattin sadece kendi fazinda calisir: Robot 1 kapi montajinda,
% Robot 2 kaynakta, Robot 3 kontrolde. Kendi fazini kayittan kesip aliyoruz.
fazKume = {[2 3], 5, 7};                 % her robotun calistigi fazlar
progAd = {'prog1', 'prog2', 'prog3'};
for i = 1:3
    idx = find(ismember(kayit.faz, fazKume{i}));
    idx = idx(1):idx(end);
    q   = kayit.q{i}(idx, :);
    % NEDEN: Hesaplanmis tork kontrolcusu sadece aciyi degil, istenen hizi ve ivmeyi
    % de ister. Bunlari aci tablosunun sayisal turevinden elde ediyoruz.
    qd  = gradient(q', dtp)';            % sayisal turev (merkezi fark)
    qdd = gradient(qd', dtp)';
    tp  = (0:numel(idx)-1)' * dtp;
    % Ek sutunlar: Robot 1 kapiyi tutuyor mu (dinamik ve kontrolcu 15 kg'i bilsin),
    % Robot 2 hangi kaynagi yapiyor, Robot 3'un kamerasi acik mi.
    yuk = zeros(numel(idx), 1);  olay = zeros(numel(idx), 1);
    switch i
        case 1, yuk  = double(kayit.kapi(idx) == 1);
        case 2, olay = kayit.kaynak(idx);
        case 3, olay = kayit.kamera(idx);
    end
    tut = kayit.tutucu(idx);
    % Hepsini tek bir tabloda birlestiriyoruz; Simulink'teki 'Robot Programi'
    % sabit blogu bu tabloyu okur.
    prog = [tp q qd qdd yuk olay tut];
    % Basta ve sonda robot hazir pozunda, hiz ve ivme sifir
    prog([1 end], 8:19) = 0;
    % Simulink bloklari degiskenleri MATLAB calisma alanindan (base) okudugu icin
    % tabloyu ve baslangic acisini oraya koyuyoruz.
    assignin('base', progAd{i}, prog);
    assignin('base', sprintf('q0_%d', i), q(1,:)');
    fprintf('Robot %d programi: %d adim, %.1f s\n', i, numel(idx), tp(end));
end

% Konveyor ve hat parametreleri
% NEDEN: Konveyoru zamana bagli degil, gercek bir motor gibi modelliyoruz.
% Kp: konum hatasini hiza ceviren kazanc, tau: motorun tepki suresi.
KONV.xGiris  = P.arabaGiris;   % baslangic konumu (m)
KONV.vMaks   = P.bantHizi;     % azami bant hizi (m/s)
KONV.Kp      = 1.2;            % konum kontrol kazanci (1/s)
KONV.tau     = 0.3;            % bant motoru zaman sabiti (s)

% Guvenlik senaryosu (Adim 4): bakim operatoru Robot 2 calisirken hucreye girer.
% Yol: [Robot 2 baslangicindan itibaren zaman (s), x (m), y (m)]
%   arka koridordan gelir -> hucreler arasi koridorda ilerler (uyari alani)
%   -> bakim kapisindan hucreye girer (isik perdesi) -> bekler -> geri doner
% NEDEN: Guvenligi test etmek icin hatta giren bir operator senaryosu yazdik.
% Yol tablosu operatorun hangi saniyede nerede oldugunu verir; bilerek uyari
% alanina ve isik perdesine girecek sekilde cizildi.
if exist('GUVENLIK_SENARYOSU', 'var'), GUV.aktif = double(GUVENLIK_SENARYOSU); else, GUV.aktif = 1; end
GUV.yol = [  6.00  5.10 -4.40 ;
             7.90  5.10 -2.50 ;
             8.75  5.95 -2.50 ;
            12.00  5.95 -2.50 ;
            12.85  5.10 -2.50 ;
            14.75  5.10 -4.40 ];
% Lazer tarayici Robot 2'nin tabanina gore mesafe olcer; hucre siniri isik
% perdesinin korudugu alandir.
GUV.robotXY = P.tabanXY(2,:);          % lazer tarayici merkezi: Robot 2 tabani
GUV.hucre   = [5.6 8.5 -3.6 -1.4];     % hucre siniri [xmin xmax ymin ymax]

% Kontrolcu secimi ve tork sinirlari
% Hangi kontrolcunun kullanilacagi; simulink_3_calistir iki kontrolcuyu sirayla dener.
if ~exist('KONTROLCU', 'var'), KONTROLCU = 1; end   % 1: PID+G   2: hesaplanmis tork
Kpar = simulink_6_kontrol_parametreleri();
TAU_MAX = Kpar.tauMax(:);

% Simulasyon ayarlari
% NEDEN: 10 ms sabit adim. Gercek robot kontrolculeri de bu mertebede (100 Hz-1 kHz)
% calisir ve dijital kontrolcu sabit adim gerektirir.
SIM.adim = 0.01;       % sabit adim (s), ode4; dijital kontrolcu 100 Hz
SIM.bitis = 120;       % ust sinir; hat bitince "Stop" blogu durdurur

% Bu fonksiyonlar modeli persistent olarak saklar; eski model kalmasin diye siliyoruz.
clear simulink_4_robot_dinamigi simulink_5_kontrolcu   % kalici (persistent) modeller tazelensin
fprintf('Adim 2 hazirlik tamam.\n');
