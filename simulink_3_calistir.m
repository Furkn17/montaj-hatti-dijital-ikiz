% ==========================================================================
% DOSYA    : simulink_3_calistir.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (3/6)
% GOREVI   : Simulink modelini iki kontrolcuyle calistirir, sonuc tablosunu ve grafikleri
%            uretir, fiziksel sonucu 3B sahnede oynatir.
% KULLANAN : PROJE_CALISTIR (SECIM 3, 4)
% ==========================================================================
%% ADIM 2 - Simulink fizik modelini kur, calistir, karsilastir ve oynat
% -------------------------------------------------------------------------
%  1) simulink_1_hazirlik      : robot programlari ve parametreler
%  2) simulink_2_model_olustur : fabrika_adim2.slx modelini sifirdan kurar
%  3) Model iki kontrolcuyle calistirilir:
%        1 = PID + yercekimi kompanzasyonu
%        2 = Hesaplanmis tork (ters dinamik kontrol)
%  4) Takip hatasi, tork, enerji ve cevrim suresi karsilastirilir
%  5) Secilen kontrolcunun FIZIKSEL simulasyon sonucu 3B sahnede oynatilir
% Not: Once kinematik_1_hat_plani en az bir kez calistirilmis olmali.
% -------------------------------------------------------------------------
% Ayarlar PROJE_CALISTIR.m'den gelebilir; gelmezse asagidaki varsayilanlar kullanilir.
% NEDEN: Onceki calismadan kalan degiskenler sonucu bozmasin diye temizliyoruz,
% ama PROJE_CALISTIR'in gonderdigi ayarlari koruyoruz.
clearvars -except SIMULE_ET KARSILASTIR OYNAT OYNAT_KONTROLCU VIDEO_KAYDET GUVENLIK_SENARYOSU
clc; close all;

% Script tek basina calistirilirsa da calissin diye her ayar icin varsayilan deger.
if ~exist('SIMULE_ET', 'var'),          SIMULE_ET = true;          end  % false: kayitli sonuclari yukle
if ~exist('KARSILASTIR', 'var'),        KARSILASTIR = true;        end  % true: iki kontrolcu de calisir
if ~exist('OYNAT', 'var'),              OYNAT = true;              end  % sonucu 3B sahnede oynat
if ~exist('OYNAT_KONTROLCU', 'var'),    OYNAT_KONTROLCU = 1;       end  % 1: PID+G, 2: hesaplanmis tork
if ~exist('VIDEO_KAYDET', 'var'),       VIDEO_KAYDET = false;      end  % true: fabrika_adim2.mp4
if ~exist('GUVENLIK_SENARYOSU', 'var'), GUVENLIK_SENARYOSU = true; end  % operator Robot 2 hucresine girer

% Robot programlarini ve model parametrelerini hazirla (Simulink bunlari okur).
simulink_1_hazirlik;

kontrolAd = {'PID + yerçekimi kompanzasyonu', 'Hesaplanmış tork'};
% NEDEN: Projenin ana sorusu iki kontrolcuden hangisinin daha iyi oldugu.
% Ayni hatti ayni kosullarda iki kez calistirip sonuclari karsilastiriyoruz.
if KARSILASTIR, liste = [1 2]; else, liste = OYNAT_KONTROLCU; end
% Sonuclari analiz ederken uc noktasi konumunu hesaplamak icin robot modeli.
[robotK, ~] = robot_1_model();
if SIMULE_ET
    % Modeli her seferinde koddan yeniden kuruyoruz; boylece model dosyasi ile kod
    % hicbir zaman birbirinden farkli olamaz.
    mdl = simulink_2_model_olustur();
    open_system(mdl);
    HAM = cell(1, 2);
    for m = liste
        % Kontrolcu secimini degistirip modeli calistir. Fonksiyonlarin hafizasi
        % (persistent) her kosuda temizlenir ki onceki kosudan bir sey kalmasin.
        KONTROLCU = m;
        clear simulink_4_robot_dinamigi simulink_5_kontrolcu
        fprintf('\n=== Simulasyon: %s ===\n', kontrolAd{m});
        tic;
        % Asil fizik simulasyonu: Simulink modeli 10 ms adimla bastan sona calisir.
        out = sim(mdl);
        fprintf('Simulasyon suresi (bilgisayar): %.1f s\n', toc);
        % To Workspace bloklarindan gelen kayitlari duz tabloya cevirip sakliyoruz.
        HAM{m} = struct('durum', duzle(out.log_durum), 'qd', duzle(out.log_qd), ...
                        'tau', duzle(out.log_tau), 'ref', duzle(out.log_ref), ...
                        'guv', duzle(out.log_guv));
    end
    % Ham sonuclari kaydediyoruz; SECIM 4 bu dosyayi kullanir ve 5-6 dakikalik
    % simulasyonu tekrar beklemeden sonuclari gosterir.
    save('fabrika_adim2_ham.mat', 'HAM', 'liste');
else
    load('fabrika_adim2_ham.mat', 'HAM', 'liste');
    fprintf('Kayitli simulasyon sonuclari yuklendi (fabrika_adim2_ham.mat).\n');
end
% Ham kayitlardan hata, tork ve enerji gibi sonuclari hesapla.
R = struct([]);
for m = liste
    r = sonucCikar(HAM{m}, robotK);
    r.ad = kontrolAd{m};
    if isempty(R), R = r; end
    R(m) = r; %#ok<SAGROW>
    fprintf('Hat cevrim suresi (simulasyon): %.2f s\n', r.t(end));
end
save('fabrika_adim2_sonuc.mat', 'R', 'kontrolAd', 'liste');

%% ---------------- Karsilastirma tablosu ----------------
% NEDEN: Sunumdaki sonuc tablosu buradan geliyor: her kontrolcu ve robot icin
% RMS hata, en buyuk hata, en buyuk tork ve harcanan enerji.
fprintf('\n%-32s %-8s %12s %12s %12s %12s\n', 'Kontrolcu', 'Robot', 'RMS hata(mm)', 'Maks(mm)', 'Maks tork', 'Enerji(kJ)');
for m = liste
    for i = 1:3
        fprintf('%-32s %-8s %12.2f %12.2f %12.0f %12.2f\n', R(m).ad, sprintf('R%d', i), ...
            R(m).rmsHata(i), R(m).maksHata(i), R(m).maksTork(i), R(m).enerji(i) / 1000);
    end
end

%% ---------------- Rapor grafikleri ----------------
% Iki kontrolcu her grafikte hep ayni renkte: mavi PID, turuncu hesaplanmis tork.
renk = [0.00 0.45 0.74; 0.85 0.33 0.10];
% 1) Uc (TCP) takip hatasi - her robot
% Grafik 1: uc noktasi takip hatasi. Robot 1'de kapinin tasindigi aralik sari
% bantla isaretlenir; PID'nin hatasinin tam orada arttigini gostermek icin.
figure('Name', 'Takip hatası', 'Color', 'w', 'Position', [60 60 1100 750]);
for i = 1:3
    subplot(3, 1, i); hold on; grid on;
    for m = liste
        plot(R(m).t, R(m).tcpHata(:, i), 'LineWidth', 1.3, 'Color', renk(m,:), 'DisplayName', R(m).ad);
    end
    ylabel('Hata (mm)'); title(sprintf('%s - uç noktası takip hatası', sahne.robotAdlari{i}));
    if i == 1
        yuk = R(liste(1)).yuk1 > 0.5;
        if any(yuk)
            tY = R(liste(1)).t(yuk);
            yl = ylim; patch([tY(1) tY(end) tY(end) tY(1)], [yl(1) yl(1) yl(2) yl(2)], [1 0.85 0.3], ...
                  'FaceAlpha', 0.25, 'EdgeColor', 'none', 'DisplayName', 'Kapı taşınıyor (+15 kg)');
        end
        legend('Location', 'northeast');
    end
end
xlabel('Zaman (s)');

% 2) Robot 1 omuz ve dirsek: referans / gercek / tork
% Grafik 2: Robot 1'in omuz ve dirsegi. Ust satir aci takibini, alt satir motor
% torkunu gosterir; iki kontrolcu arasindaki asil fark torkta gorunur.
m1 = liste(1);
figure('Name', 'Robot 1 eklem 2-3', 'Color', 'w', 'Position', [100 80 1100 700]);
for j = 2:3
    subplot(2, 2, j-1); hold on; grid on;
    plot(R(m1).t, rad2deg(R(m1).qref{1}(:, j)), 'k--', 'LineWidth', 1.2, 'DisplayName', 'Referans');
    for m = liste
        plot(R(m).t, rad2deg(R(m).q{1}(:, j)), 'LineWidth', 1.2, 'Color', renk(m,:), 'DisplayName', R(m).ad);
    end
    title(sprintf('Robot 1 - eklem %d açısı', j)); ylabel('Açı (°)'); legend('Location', 'best');
    subplot(2, 2, j+1); hold on; grid on;
    for m = liste
        plot(R(m).t, R(m).tau{1}(:, j), 'LineWidth', 1.2, 'Color', renk(m,:), 'DisplayName', R(m).ad);
    end
    title(sprintf('Robot 1 - eklem %d motor torku', j)); ylabel('Tork (Nm)'); xlabel('Zaman (s)');
end

% 3) Hat: araba konumu ve Stateflow fazi
% Grafik 3: arabanin konveyordeki konumu ve Stateflow hat yoneticisinin hangi
% durumda oldugu. Araba istasyonlarda durur, robot isini bitirince ilerler.
figure('Name', 'Hat yöneticisi', 'Color', 'w', 'Position', [140 100 1000 500]);
subplot(2, 1, 1); plot(R(m1).t, R(m1).x, 'k', 'LineWidth', 1.5); grid on;
ylabel('x (m)'); title('Araba konumu (konveyör dinamiği)');
subplot(2, 1, 2); stairs(R(m1).t, R(m1).faz, 'LineWidth', 1.5); grid on;
ylim([0.5 8.5]); yticks(1:8); ylabel('Faz'); xlabel('Zaman (s)');
title('Stateflow hat yöneticisi - aktif durum');

% 4) Guvenlik senaryosu: operator mesafesi, hiz carpani, Robot 2 uc hizi
% Grafik 4: guvenlik senaryosu. Operator mesafesi, hiz carpani ve Robot 2'nin
% uc hizi alt alta; operator yaklasinca robotun yavaslayip durdugunu gosterir.
if any(R(m1).opGor > 0.5)
    figure('Name', 'Güvenlik senaryosu', 'Color', 'w', 'Position', [180 120 1000 750]);
    t = R(m1).t;  dtk = t(2) - t(1);
    % Uc noktasi hizi: ardisik konum farki / zaman adimi.
    vUc = [0; vecnorm(diff(R(m1).tcp{2}), 2, 2) / dtk];
    subplot(3, 1, 1); hold on; grid on;
    d = R(m1).mesafe;  d(R(m1).opGor < 0.5) = NaN;
    plot(t, d, 'k', 'LineWidth', 1.5);
    yline(2.0, '--', 'Uyarı alanı (2.0 m)', 'Color', [0.9 0.5 0]);
    ylabel('Mesafe (m)'); title('Operatörün Robot 2 tabanına uzaklığı (lazer tarayıcı)');
    subplot(3, 1, 2); hold on; grid on;
    plot(t, R(m1).hiz2, 'b', 'LineWidth', 1.5);
    stairs(t, R(m1).guvDurum / 2, 'r', 'LineWidth', 1);
    ylim([-0.1 1.1]); ylabel('Hız çarpanı');
    legend('Hız çarpanı (hız sınırlayıcı çıkışı)', 'Güvenlik durumu (0 normal, 0.5 yavaş, 1 durdurma)', 'Location', 'best');
    title('Stateflow güvenlik denetleyicisi');
    subplot(3, 1, 3); grid on;
    plot(t, vUc, 'Color', [0.85 0.33 0.10], 'LineWidth', 1.3);
    ylabel('Hız (m/s)'); xlabel('Zaman (s)'); title('Robot 2 uç noktası (TCP) hızı');
    fprintf('Guvenlik: yavas mod %.1f s, koruyucu durdurma %.1f s\n', ...
        sum(R(m1).guvDurum == 1) * dtk, sum(R(m1).guvDurum == 2) * dtk);
end

%% ---------------- 3B oynatma ----------------
% NEDEN: Simulink sadece sayi uretir. Sonucu gozle gormek icin fiziksel
% simulasyonun eklem acilarini Adim 1'deki 3B sahnede oynatiyoruz.
if OYNAT
    r = R(OYNAT_KONTROLCU);
    ayar.video = VIDEO_KAYDET;  ayar.kamera = true;  ayar.videoAdi = 'fabrika_adim2.mp4';
    ayar.altBaslik = 'SİMULİNK FİZİK MODELİ';
    n = numel(r.t);
    % Ekranda her karede kontrolcunun adi ve o anki uc hatasi yazsin.
    ayar.ekBilgi = cell(n, 2);
    for f = 1:n
        ayar.ekBilgi{f,1} = sprintf('Kontrolcü   : %s', ternary(OYNAT_KONTROLCU == 1, 'PID+G', 'Hesap. tork'));
        ayar.ekBilgi{f,2} = sprintf('Uç hatası   : %5.2f mm', max(r.tcpHata(f,:)));
    end
    dunya_6_sahne_oynat(sahne, r.T, ayar);
end

%% ========================= YARDIMCI FONKSIYONLAR =========================
function A = duzle(A)
% To Workspace, sutun vektoru sinyalleri [sinyal x 1 x zaman] olarak kaydeder;
% bunu [zaman x sinyal] tablosuna cevirir.
% NEDEN: To Workspace vektor sinyalleri 3 boyutlu dizi olarak kaydediyor.
% Ilk denemede grafikler bu yuzden 0.85 s gibi gorunuyordu. Diziyi
% [zaman x sinyal] tablosuna ceviriyoruz.
if ndims(A) == 3
    A = reshape(permute(A, [3 1 2]), size(A, 3), []);
end
end

function r = sonucCikar(H, robotK)
% Simulink kayitlarini analiz ve oynatma icin duzenler.
% Kayit tablolarini ayir; uzunluklari esitle (bloklar bir adim farkli bitebilir).
L  = H.durum;   Qd = H.qd;   Tq = H.tau;   Qr = H.ref;
if isfield(H, 'guv'), Gv = H.guv; else, Gv = zeros(size(L,1), 6); Gv(:,6) = 99; end
n = min([size(L,1) size(Qd,1) size(Tq,1) size(Qr,1) size(Gv,1)]);
L = L(1:n,:);  Qd = Qd(1:n,:);  Tq = Tq(1:n,:);  Qr = Qr(1:n,:);  Gv = Gv(1:n,:);
% Kayit sutunlarina anlamli isimler veriyoruz: operator konumu, hiz carpani,
% guvenlik durumu, araba konumu, hat fazi, kapi yuku.
r.opX = Gv(:,1);  r.opY = Gv(:,2);  r.opGor = Gv(:,3);
r.hiz2 = Gv(:,4);  r.guvDurum = round(Gv(:,5));  r.mesafe = Gv(:,6);
r.t = L(:,1);  r.x = L(:,20);
r.faz = max(1, round(L(:,21)));
r.yuk1 = L(:,22);
for i = 1:3
    c = (1:6) + 6*(i-1);
    r.q{i} = L(:, c + 1);  r.qd{i} = Qd(:, c);  r.tau{i} = Tq(:, c);  r.qref{i} = Qr(:, c);
end
% Uc noktasi (TCP) konum hatasi (mm)
% NEDEN: Hatayi eklem acisinda degil uc noktasinda (mm) olcuyoruz, cunku is uc
% noktasinda yapilir. Gercek acilarla ve istenen acilarla ileri kinematik
% hesaplanir, iki nokta arasindaki mesafe hatadir.
r.tcpHata = zeros(n, 3);
for i = 1:3
    r.tcp{i} = zeros(n, 3);
    for f = 1:n
        Ta = getTransform(robotK, r.q{i}(f,:), 'arac');
        Tr = getTransform(robotK, r.qref{i}(f,:), 'arac');
        r.tcp{i}(f,:) = Ta(1:3,4)';
        r.tcpHata(f, i) = 1000 * norm(Ta(1:3,4) - Tr(1:3,4));
    end
    % RMS genel kaliteyi, maksimum en kotu ani gosterir.
    r.rmsHata(i)  = sqrt(mean(r.tcpHata(:, i).^2));
    r.maksHata(i) = max(r.tcpHata(:, i));
    r.maksTork(i) = max(abs(r.tau{i}(:)));
    dtk = r.t(2) - r.t(1);
    % Enerji: her eklemde |tork x acisal hiz| zaman boyunca toplanir (mekanik is).
    r.enerji(i)   = sum(sum(abs(r.tau{i} .* r.qd{i}))) * dtk;   % mekanik is (J)
end
% 3B sahne icin durum matrisi (sutunlar kinematik_1_hat_plani ile ayni)
% NEDEN: 3B sahne oynatici Adim 1'deki tablo bicimini bekliyor. Simulink
% sonuclarini ayni 28 sutunlu bicime cevirince ayni oynaticiyi kullanabiliyoruz.
T = zeros(n, 28);
T(:, 1:6) = r.q{1};  T(:, 7:12) = r.q{2};  T(:, 13:18) = r.q{3};
T(:, 19) = r.x;
% Kapinin durumu: 0 rafta, 1 robotun elinde, 2 arabaya takili.
kapi = zeros(n, 1);  tasindi = false;
for f = 1:n
    if r.yuk1(f) > 0.5, kapi(f) = 1; tasindi = true;
    elseif tasindi,     kapi(f) = 2;
    end
end
T(:, 20) = kapi;
T(:, 21) = round(L(:,23));
T(:, 22) = round(L(:,24));                 % kamera: 0 kapali, 1 tarama, 2 fotograf
T(:, 23) = L(:,25);
faz = r.faz;  faz(faz == 2 & kapi >= 1) = 3;
T(:, 24) = faz;
T(:, 25) = r.opGor;  T(:, 26) = r.opX;  T(:, 27) = r.opY;  T(:, 28) = r.guvDurum;
r.T = T;
end

function c = ternary(k, a, b)
% Kucuk yardimci: kosula gore iki metinden birini secer.
if k, c = a; else, c = b; end
end
