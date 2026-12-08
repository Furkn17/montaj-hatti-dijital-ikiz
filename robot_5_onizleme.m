% ==========================================================================
% DOSYA    : robot_5_onizleme.m
% GRUP     : ROBOT  (5/5)
% GOREVI   : Tek robotu yakindan gosterir; eklemleri durdurulana kadar oynatir (SECIM 5).
% KULLANAN : PROJE_CALISTIR (SECIM 5)
% ==========================================================================
%% ROBOT ONIZLEME - Tek robotu yakindan inceleme (rapor ekran goruntuleri icin)
% Robotu kaidesiyle birlikte cizer ve 6 eklemi sirayla hareket ettirir.
% Boylece her eklemin nerede oldugunu ve nasil dondugunu gorebilirsin.
% Durdurmak icin robot penceresinde bir tusa bas ya da pencereyi kapat.
% VIDEO_KAYDET = true ise animasyon robot_onizleme.mp4 olarak kaydedilir
% (Ctrl+C ile durdurma, video bozulur; tusa bas).
% NEDEN: Temiz bir baslangic; sadece video ayarini koruyoruz.
clearvars -except VIDEO_KAYDET; clc; close all;
if ~exist('VIDEO_KAYDET', 'var'), VIDEO_KAYDET = false; end   % true: robot_onizleme.mp4 kaydet

% NEDEN: Sunumda robotun tasarimini anlatirken tek robotu fabrikadan bagimsiz,
% yakindan gostermek icin ayri bir sahne kuruyoruz.
[robot, dh] = robot_1_model();
fig = figure('Name', 'Robot önizleme', 'Color', [0.93 0.94 0.96], 'Position', [100 60 950 850]);
% Esit eksen olcegi (robot basik gorunmesin), eksenler gizli, sabit kamera acisi.
ax = axes('Parent', fig); hold(ax, 'on'); axis(ax, 'equal'); axis(ax, 'off');
xlim(ax, [-1.3 1.6]); ylim(ax, [-1.3 1.3]); zlim(ax, [-0.31 1.9]);
view(ax, -38, 18);

% Zemin, kaide, robotun kendisi ve ucundaki kucuk bir tutucu.
zS = cizim_5_stil([0.62 0.64 0.66], false);
patch('Parent', ax, 'XData', [-1.3 1.6 1.6 -1.3], 'YData', [-1.3 -1.3 1.3 1.3], ...
      'ZData', -0.30*ones(1,4), zS{:});
cizim_1_kutu(ax, [0 0 -0.15], [0.5 0.5 0.3], [0.30 0.31 0.33]);
g = robot_3_gorsel_olustur(ax, eye(4), dh, []);
cizim_2_silindir(g.arac, [0 0 -0.15], [0 0 -0.135], 0.055, 0.055, [0.74 0.76 0.79]);
cizim_1_kutu(g.arac, [0 0 -0.105], [0.09 0.22 0.06], [0.24 0.25 0.27]);
% Iki isik: biri ana isik, digeri golgeli tarafi hafif aydinlatan dolgu isigi.
light(ax, 'Position', [3 -5 6], 'Style', 'infinite');
light(ax, 'Position', [-3 4 4], 'Style', 'infinite', 'Color', [0.45 0.48 0.55]);

% Baslangic: ust kol dik, on kol yatay
% Baslangic pozu: robotun butun eklemleri gorunecek sekilde acik bir durus.
qHazir = deg2rad([0 90 0 0 -90 0]);
% Her eklem ne kadar sallansin: eklemin hareket araligina ve gorunurluge gore secildi.
genlik = deg2rad([60 35 40 90 60 120]);   % her eklemin salinim genligi
robot_4_gorsel_guncelle(robot, g, qHazir);
title(ax, 'Kendi tasarımımız: 6 eksenli endüstriyel robot', 'FontSize', 14);
if VIDEO_KAYDET
    % Video kaydi: LinkedIn ve sunum yedegi icin animasyonu mp4 olarak yaziyoruz.
    vw = VideoWriter('robot_onizleme.mp4', 'MPEG-4');
    vw.FrameRate = 30;  vw.Quality = 95;
    open(vw);
    fprintf('Video kaydi basladi. Durdurmak icin robot penceresinde bir tusa bas.\n');
end
pause(1);
% Pencereyi kapatana ya da bir tusa basana kadar surekli doner.
% Faz 1-6: eklemler tek tek, faz 7: tum eklemler birlikte.
% Kapatma tusu (X) once sadece "dur" isareti koyar; video duzgun kapandiktan
% sonra pencere kapanir. Boylece kayit yarida bozulmaz.
set(fig, 'KeyPressFcn', @(f,~) setappdata(f, 'dur', true));
set(fig, 'CloseRequestFcn', @(f,~) setappdata(f, 'dur', 'kapat'));
% Animasyon devam etsin mi? Pencere acik VE durdurma isareti yoksa evet.
devam = @() isvalid(fig) && ~isappdata(fig, 'dur');
% Tum eklemler birlikte hareket ederken hepsi ayni anda ayni yone gitmesin diye
% her ekleme farkli bir faz kaymasi veriyoruz; hareket daha dogal gorunur.
faz = [0 1.1 2.3 0.6 1.7 2.9];             % faz 7 icin eklem faz kaymalari
% NEDEN: MPEG-4 videoda her kare ayni boyutta olmali. Pencere buyutulurse kayit
% hata verip bozuluyordu; ilk karenin boyutunu sabitleyip sonrakileri ona uyduruyoruz.
kareBoyut = [];                            % ilk karenin boyutu (pencere buyutulse de sabit kalir)
% try-catch: animasyon sirasinda bir hata olsa bile asagida video duzgun kapatilsin.
try
    % Kullanici durdurana kadar tekrar eden ana dongu.
    while devam()
        for j = 1:7
            for t = linspace(0, 2*pi, 60 + 60*(j == 7))
                if ~devam(), break; end
                q = qHazir;
                if j <= 6
                    q(j) = q(j) + genlik(j) * sin(t);
                    baslik = sprintf('Eklem %d hareket ediyor  (q%d = %5.1f°)', j, j, rad2deg(q(j)));
                else
                    q = q + 0.6 * genlik .* sin(t + faz);
                    baslik = 'Tüm eklemler birlikte';
                end
                robot_4_gorsel_guncelle(robot, g, q);
                title(ax, baslik, 'FontSize', 14);
                drawnow;
                if VIDEO_KAYDET && devam()
                    kare = getframe(fig);
                    if isempty(kareBoyut)
                        kareBoyut = 2*floor(size(kare.cdata, [1 2])/2);   % MPEG-4 cift boyut ister
                    end
                    if ~isequal(size(kare.cdata, [1 2]), kareBoyut)
                        kare.cdata = imresize(kare.cdata, kareBoyut);
                    end
                    writeVideo(vw, kare.cdata);
                end
                pause(0.03);
            end
            if ~devam(), break; end
        end
    end
% Hata olursa sessizce gecmek yerine ne oldugunu yaziyoruz.
catch hata
    warning('Animasyon durdu: %s', hata.message);
end
if VIDEO_KAYDET
    % Video dosyasinin sonu ancak close ile yazilir; yazilmazsa video acilmaz.
    close(vw);                             % her durumda videoyu duzgun kapat
    fprintf('Video kaydedildi: %s\n', fullfile(pwd, 'robot_onizleme.mp4'));
end
% Pencere hala aciksa normal kapatma davranisini geri ver ve robotu baslangic
% pozuna dondur (ya da X'e basildiysa pencereyi simdi kapat).
if isvalid(fig)
    set(fig, 'CloseRequestFcn', 'closereq');
    if isequal(getappdata(fig, 'dur'), 'kapat')
        delete(fig);
    else
        robot_4_gorsel_guncelle(robot, g, qHazir);
        title(ax, 'Kendi tasarımımız: 6 eksenli endüstriyel robot', 'FontSize', 14);
    end
end
