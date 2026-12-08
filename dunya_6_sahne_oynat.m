function dunya_6_sahne_oynat(sahne, T, ayar)
% ==========================================================================
% DOSYA    : dunya_6_sahne_oynat.m
% GRUP     : DUNYA  (6/6)
% GOREVI   : 3B sahneyi kurar ve hareket tablosunu kare kare oynatir: robotlar, araba, kapi,
%            kaynak kivilcimi, canli kamera paneli, kalite analizi paneli, operator,
%            isik kuleleri ve bilgi paneli (HUD). Video kaydi da burada yapilir.
% KULLANAN : kinematik_1_hat_plani (SECIM 1-2), simulink_3_calistir (SECIM 3-4)
% ==========================================================================
%DUNYA_6_SAHNE_OYNAT  Fabrika sahnesini kurar ve verilen zaman cizelgesini oynatir.
%   sahne : fabrika_adim1_kayit.mat icindeki sahne yapisi
%   T     : her satiri bir kare olan durum matrisi (sutunlar sahne.C ile tanimli)
%   ayar  : .video (true/false), .kamera (true/false), .videoAdi, .altBaslik
%           .ekBilgi (istege bagli: her kare icin HUD'a eklenecek satir, cell)
% NEDEN: Bu fonksiyon iki yerden cagriliyor: Adim 1 (kinematik plan) ve Adim 2
% (Simulink fizik sonucu). Ikisi de ayni tablo bicimini verdigi icin ayni sahne
% oynaticiyi kullaniyoruz; sahneyi iki kez yazmaya gerek kalmiyor.
% Ayar verilmezse varsayilan degerler kullanilir.
if nargin < 3, ayar = struct(); end
if ~isfield(ayar, 'video'),     ayar.video = false; end
if ~isfield(ayar, 'kamera'),    ayar.kamera = true; end
if ~isfield(ayar, 'videoAdi'),  ayar.videoAdi = 'fabrika.mp4'; end
if ~isfield(ayar, 'altBaslik'), ayar.altBaslik = 'DİJİTAL İKİZ'; end
VIDEO_KAYDET = ayar.video;  KAMERA_TAKIP = ayar.kamera;
% Sahne bilgilerini kisa isimli degiskenlere ac (kodun okunmasi kolaylassin).
P = sahne.P;  Ttaban = sahne.Ttaban;  C = sahne.C;  dt = sahne.dt;
kaynakYerel = sahne.kaynakYerel;  nKaynak = size(kaynakYerel, 1);
fazAdlari = sahne.fazAdlari;  robotAdlari = sahne.robotAdlari;
Tkapi_raf = sahne.Tkapi_raf;  Tkapi_yedek = sahne.Tkapi_yedek;
Taraba_kapi = sahne.Taraba_kapi;  Tarac_kapi = sahne.Tarac_kapi;
arabaT = @(x) trvec2tform([x 0 P.konveyorZ]);
% Robot modeli: eklem acilarindan parca konumlarini hesaplamak icin.
[robot, dh] = robot_1_model();
nKare = size(T, 1);
% Guvenlik senaryosu sutunlari (Adim 4). Eski kayitlarda yoksa sifirla doldur.
% Guvenlik sutunlari sonradan eklendi; eski kayitlar da calissin diye eksik
% sutunlari sifirla dolduruyoruz.
if size(T, 2) < 28, T(:, end+1:28) = 0; end
C.opGor = 25;  C.opX = 26;  C.opY = 27;  C.guv = 28;
fprintf('Sahne oynatici v4 (kamera + guvenlik)\n');

%% 4) FABRIKA DUNYASINI CIZ
% Ana pencere ve 3B eksen: esit olcek (sekiller bozulmasin), eksen cizgileri gizli.
fig = figure('Name', 'Otomobil Montaj Hattı - Dijital İkiz', 'Color', [0.93 0.94 0.96], ...
             'Position', [30 30 1500 850]);
ax = axes('Parent', fig, 'Position', [0 0 1 0.95]); hold(ax, 'on');
axis(ax, 'equal'); axis(ax, 'off');
xlim(ax, [-4 16]); ylim(ax, [-4.5 4.5]); zlim(ax, [0 3.5]);
view(ax, -32, 24);

% Once sabit dunya (zemin, konveyor, citler, dolaplar), sonra araba.
E = dunya_1_fabrika_ortam(ax, P, Ttaban, robotAdlari);
A = dunya_2_araba(ax, [0.10 0.30 0.55]);
set(A.tf, 'Matrix', arabaT(P.arabaGiris));

% Kaynak izleri (baslangicta gizli, arabayla birlikte hareket eder)
% NEDEN: Kaynak izleri arabanin icine (A.tf) eklenir ki araba ilerleyince izler
% de onunla gitsin. Baslangicta gizli; robot o noktaya kaynak yapinca gorunur.
G.isaret = gobjects(1, nKaynak);
for k = 1:nKaynak
    G.isaret(k) = line('Parent', A.tf, 'XData', kaynakYerel(k,1), 'YData', -0.936, ...
        'ZData', kaynakYerel(k,3), 'LineStyle', 'none', 'Marker', 'o', 'MarkerSize', 6, ...
        'MarkerFaceColor', [0.30 0.25 0.20], 'MarkerEdgeColor', [0.1 0.1 0.1], 'Visible', 'off');
end

% Kapilar
% Takilacak kapi rafta baslar; yanindaki yedek kapi sadece dekor.
G.kapi = dunya_3_kapi(ax, A.renk);   set(G.kapi, 'Matrix', Tkapi_raf);
yedek  = dunya_3_kapi(ax, A.renk);   set(yedek,  'Matrix', Tkapi_yedek);

% Robotlar (grafit govde + kirmizi motor kapaklari)
% Uc robot ayni tasarimin uc kopyasi; sadece tabanlari ve uc araclari farkli.
tema.ana = [0.24 0.25 0.27];  tema.vurgu = [0.78 0.07 0.10];
tema.metal = [0.74 0.76 0.79]; tema.koyu = [0.08 0.08 0.09];
for i = 1:3
    G.robot(i) = robot_3_gorsel_olustur(ax, Ttaban{i}, dh, tema);
end

% --- Robot 1: paralel parmakli tutucu ---
% NEDEN: Her robotun ucuna isine uygun arac takiyoruz. Robot 1: paralel parmakli
% tutucu. Parmaklar ayri kaplarda (hgtransform), boylece acilip kapanabiliyor.
T1a = G.robot(1).arac;
cizim_2_silindir(T1a, [0 0 -0.15], [0 0 -0.135], 0.055, 0.055, tema.metal);
cizim_1_kutu(T1a, [0 0 -0.105], [0.09 0.22 0.06], tema.ana);
cizim_1_kutu(T1a, [ 0.047 0 -0.105], [0.006 0.18 0.045], tema.vurgu);
cizim_1_kutu(T1a, [-0.047 0 -0.105], [0.006 0.18 0.045], tema.vurgu);
cizim_1_kutu(T1a, [0 0 -0.07], [0.05 0.24 0.014], tema.metal);
G.parmak = gobjects(1, 2);
for j = 1:2
    sg = 3 - 2*j;                                   % +1 / -1
    G.parmak(j) = hgtransform('Parent', T1a);
    cizim_1_kutu(G.parmak(j), [0 0 -0.035], [0.05 0.016 0.07], tema.metal);
    cizim_1_kutu(G.parmak(j), [0 -sg*0.009 -0.015], [0.045 0.004 0.04], tema.koyu);   % kaucuk ped
end
% --- Robot 2: punta kaynak torcu ---
% Robot 2: punta kaynak tabancasi. Kivilcim, kaynak aninda tabancanin ucunda
% yanip sonen sari bir yildiz isaretiyle gosterilir.
T2a = G.robot(2).arac;
cizim_2_silindir(T2a, [0 0 -0.15], [0 0 -0.135], 0.055, 0.055, tema.metal);
cizim_2_silindir(T2a, [0 0 -0.135], [0 0 -0.08], 0.045, 0.035, [0.15 0.20 0.35]);
cizim_2_silindir(T2a, [0 0 -0.08], [0 0 -0.025], 0.022, 0.020, tema.koyu);
cizim_2_silindir(T2a, [0 0 -0.025], [0 0 0], 0.018, 0.010, [0.75 0.45 0.20]);
G.kivilcim = line('Parent', ax, 'XData', NaN, 'YData', NaN, 'ZData', NaN, 'LineStyle', 'none', ...
        'Marker', 'p', 'MarkerSize', 18, 'MarkerFaceColor', [1 0.85 0], 'MarkerEdgeColor', [1 0.4 0]);
% --- Robot 3: endustriyel kamera + gorus konisi ---
% Robot 3: endustriyel kamera ve iki LED. Yesil yari saydam koni kameranin
% gordugu alani gosterir; fotograf aninda beyaz parlar (flas).
T3a = G.robot(3).arac;
cizim_2_silindir(T3a, [0 0 -0.15], [0 0 -0.135], 0.055, 0.055, tema.metal);
cizim_1_kutu(T3a, [0 0 -0.09], [0.10 0.13 0.09], [0.86 0.87 0.89]);
cizim_2_silindir(T3a, [0 0 -0.045], [0 0 -0.005], 0.032, 0.030, tema.koyu);
cizim_2_silindir(T3a, [0 0 -0.005], [0 0 0], 0.026, 0.026, [0.20 0.35 0.60]);
cizim_1_kutu(T3a, [ 0.042 0 -0.045], [0.012 0.03 0.012], [1 1 0.9]);
cizim_1_kutu(T3a, [-0.042 0 -0.045], [0.012 0.03 0.012], [1 1 0.9]);
Vk = [0 0 0; -0.25 -0.18 0.32; 0.25 -0.18 0.32; 0.25 0.18 0.32; -0.25 0.18 0.32];
Fk = [1 2 3; 1 3 4; 1 4 5; 1 5 2];
G.koni = patch('Parent', T3a, 'Vertices', Vk, 'Faces', Fk, 'FaceColor', [0.2 0.9 0.3], ...
        'FaceAlpha', 0.18, 'EdgeColor', [0.1 0.6 0.2], 'FaceLighting', 'none', 'Visible', 'off');
G.okYazi = text(ax, P.istasyonX(3), 0, 2.55, 'KALİTE KONTROL: BAŞARILI', 'HorizontalAlignment', 'center', ...
        'FontSize', 13, 'FontWeight', 'bold', 'Color', [0.05 0.55 0.15], 'Visible', 'off');

% Isiklandirma: ana isik + dolgu isigi
% Isiklar: bir ana isik ve golgeli tarafi aydinlatan dolgu isigi.
light(ax, 'Position', [6 -10 14], 'Style', 'infinite', 'Color', [1 1 0.97]);
light(ax, 'Position', [-6 8 10],  'Style', 'infinite', 'Color', [0.45 0.48 0.55]);

% --- Robot 3 kamerasi: resim-icinde-resim canli goruntu ---
% Kameranin gordugu sahne ayri bir eksende kurulur (istasyon 3'teki araba).
% Her karede eksenin kamerasi, Robot 3'un uc aracinin konum/yonelimine esitlenir.
% NEDEN: Kameranin ne gordugunu izleyiciye gostermek icin sag altta ikinci bir
% 3B eksen kuruyoruz. Bu eksende 3. istasyondaki araba ayrica cizilir ve her
% karede eksenin kamerasi Robot 3'un ucundaki kameranin konumuna ve yonune
% esitlenir. Yani bu panel sanal kameranin gercek goruntusudur.
panelKonum = [0.70 0.03 0.295 0.40];
G.kamPanel = uipanel(fig, 'Position', panelKonum, 'Title', ' ROBOT 3 KAMERA - CANLI ', ...
    'BackgroundColor', [0.05 0.05 0.06], 'ForegroundColor', [0.4 1 0.5], 'FontWeight', 'bold', ...
    'FontSize', 10, 'Visible', 'off');
G.kamAx = axes('Parent', G.kamPanel, 'Position', [0 0 1 1]);
hold(G.kamAx, 'on');  axis(G.kamAx, 'off');
set(G.kamAx, 'Projection', 'perspective', 'DataAspectRatio', [1 1 1]);
xlim(G.kamAx, [6 14]);  ylim(G.kamAx, [-3.5 2.5]);  zlim(G.kamAx, [0 3]);
zK = cizim_5_stil([0.50 0.52 0.55], false);
patch('Parent', G.kamAx, 'XData', [6 14 14 6], 'YData', [-3.5 -3.5 2.5 2.5], 'ZData', [0 0 0 0], zK{:});
cizim_1_kutu(G.kamAx, [10 0 0.11], [8 2.0 0.22], [0.22 0.27 0.33]);
Ak = dunya_2_araba(G.kamAx, A.renk);
TarIst3 = arabaT(P.istasyonX(3));
set(Ak.tf, 'Matrix', TarIst3);
G.kamKapi = dunya_3_kapi(G.kamAx, A.renk);
set(G.kamKapi, 'Matrix', TarIst3 * Taraba_kapi, 'Visible', 'off');
G.kamIsaret = gobjects(1, nKaynak);
for k = 1:nKaynak
    G.kamIsaret(k) = line('Parent', Ak.tf, 'XData', kaynakYerel(k,1), 'YData', -0.936, ...
        'ZData', kaynakYerel(k,3), 'LineStyle', 'none', 'Marker', 'o', 'MarkerSize', 7, ...
        'MarkerFaceColor', [0.30 0.25 0.20], 'MarkerEdgeColor', [0.1 0.1 0.1], 'Visible', 'off');
end
light(G.kamAx, 'Position', [6 -10 14], 'Style', 'infinite', 'Color', [1 1 0.97]);
light(G.kamAx, 'Position', [-6 8 10],  'Style', 'infinite', 'Color', [0.45 0.48 0.55]);
% --- Kalite analizi sonuc paneli ---
% Fotograf cekildikten sonra kamera paneli yerine analiz sonucu gosterilir:
% fotograf, bulunan kaynak noktalari (yesil halkalar) ve BASARILI / RED yazisi.
G.analizPanel = uipanel(fig, 'Position', panelKonum, 'Title', ' GÖRÜNTÜ İŞLEME - KALİTE ANALİZİ ', ...
    'BackgroundColor', [0.05 0.05 0.06], 'ForegroundColor', [1 1 1], 'FontWeight', 'bold', ...
    'FontSize', 10, 'Visible', 'off');
G.analizAx = axes('Parent', G.analizPanel, 'Position', [0.01 0.10 0.98 0.89]);
G.analizYazi = uicontrol(G.analizPanel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0 0 1 0.09], 'BackgroundColor', [0.05 0.05 0.06], 'ForegroundColor', [1 1 1], ...
    'FontSize', 11, 'FontWeight', 'bold', 'String', '');
analizYapildi = false;  kaliteRed = false;  kaliteMetin = '';

% --- Guvenlik: operator modeli ve lazer tarayici uyari alani ---
% NEDEN: Guvenlik senaryosunu gorunur yapmak icin operator ve lazer tarayicinin
% 2.0 m'lik uyari alani (turuncu kesikli daire). Ikisi de gerektiginde gorunur.
G.operator = dunya_5_operator(ax);
set(G.operator, 'Visible', 'off');
th = linspace(0, 2*pi, 90);
pR2 = P.tabanXY(2,:);
G.uyariAlani = patch('Parent', ax, 'XData', pR2(1) + 2.0*cos(th), 'YData', pR2(2) + 2.0*sin(th), ...
    'ZData', 0.004*ones(size(th)), 'FaceColor', [1 0.6 0], 'FaceAlpha', 0.18, ...
    'EdgeColor', [1 0.5 0], 'LineWidth', 2, 'LineStyle', '--', 'FaceLighting', 'none', 'Visible', 'off');
guvDurumAd = {'NORMAL', 'YAVAŞ MOD (%25)', 'KORUYUCU DURDURMA'};
oncekiGuv = 0;  opOnce = [NaN NaN];  opYaw = pi/2;

% Canli bilgi paneli (HUD)
% Sol ustteki canli bilgi paneli (HUD): zaman, araba konumu, kapi durumu,
% kaynak sayisi, kalite, guvenlik durumu ve aktif robotun eklem acilari.
G.hud = annotation(fig, 'textbox', [0.008 0.56 0.23 0.42], 'String', '', 'FontName', 'Consolas', ...
        'FontSize', 10, 'BackgroundColor', [0.07 0.09 0.13], 'Color', [0.82 0.93 1.0], ...
        'EdgeColor', [0.25 0.55 0.90], 'LineWidth', 1.5, 'Interpreter', 'none', ...
        'FitBoxToText', 'off', 'VerticalAlignment', 'top', 'Margin', 8);

%% 5) ANIMASYON
if VIDEO_KAYDET
    % Video kaydi: kare hizi tablodaki zaman adimina esit (0.05 s -> 20 kare/s),
    % boylece video gercek zamanda oynar.
    vw = VideoWriter(ayar.videoAdi, 'MPEG-4');
    vw.FrameRate = round(1/dt);
    open(vw);
end
% Kamera ayarlari
% Izleyici kamerasi: calisan istasyonu takip eden sabit acili bir kamera.
kamAz = -32; kamEl = 22; kamUzak = 11;
kamYon = [sind(kamAz)*cosd(kamEl), -cosd(kamAz)*cosd(kamEl), sind(kamEl)];
kamX = P.arabaGiris;
if KAMERA_TAKIP
    set(ax, 'CameraViewAngle', 30, 'CameraUpVector', [0 0 1]);
end
% HUD'da gosterilecek kapi durumu yazilari ve sayaclar.
kapiDurumAd = {'Rafta bekliyor', 'Robot 1 taşıyor', 'Gövdeye takıldı'};
aktifIst = 0;  kaynakSay = 0;
% ANA DONGU: tablonun her satiri bir kare. Her karede sahnedeki hareketli her
% sey o satirdaki degerlere gore guncellenir.
t0 = tic;
for f = 1:nKare
    s = T(f,:);
    faz = s(C.faz);
    % --- kamera ---
    if KAMERA_TAKIP
        switch faz
            % Kamera o an calisan istasyona doner; ani ziplamasin diye hedefe %8 adimlarla
            % yumusakca yaklasir.
            case {2, 3}, hx = P.istasyonX(1);
            case 5,      hx = P.tabanXY(2,1);
            case 7,      hx = P.istasyonX(3);
            otherwise,   hx = s(C.x);
        end
        kamX = kamX + 0.08 * (hx - kamX);
        hedefNokta = [kamX -0.3 0.9];
        set(ax, 'CameraTarget', hedefNokta, 'CameraPosition', hedefNokta + kamUzak * kamYon);
    end
    % --- robotlar ---
    for i = 1:3
        % Uc robotun 18 eklem acisini sahneye uygula (ileri kinematikle).
        robot_4_gorsel_guncelle(robot, G.robot(i), s(C.q{i}));
    end
    % --- araba ve kapi ---
    % Arabayi konveyordeki konumuna tasi.
    Tar = arabaT(s(C.x));
    set(A.tf, 'Matrix', Tar);
    % NEDEN: Kapi uc durumda farkli bir seye baglidir: rafta sabit, tasinirken
    % robotun ucuna (taban x ileri kinematik x tutucu-kapi iliskisi), takildiktan
    % sonra arabaya. Boylece kapi hep dogru yerde gorunur.
    switch s(C.kapi)
        case 0, Mk = Tkapi_raf;
        case 1, Mk = Ttaban{1} * getTransform(robot, s(C.q{1}), 'arac') * Tarac_kapi;
        otherwise, Mk = Tar * Taraba_kapi;
    end
    set(G.kapi, 'Matrix', Mk);
    % Tutucu parmaklari: 1 acik, 0 kapali; ara degerler kapanma hareketidir.
    acik = s(C.tutucu);
    set(G.parmak(1), 'Matrix', makehgtform('translate', [0  0.035 + 0.05*acik 0]));
    set(G.parmak(2), 'Matrix', makehgtform('translate', [0 -0.035 - 0.05*acik 0]));
    % --- kaynak ---
    % Kaynak aninda: kivilcimi kaynak noktasina koy (boyutu rastgele, titresin diye),
    % o noktanin kaynak izini hem ana sahnede hem kamera sahnesinde gorunur yap.
    k = s(C.kaynak);
    if k > 0
        pw = Tar * [kaynakYerel(k,:) 1]';
        set(G.kivilcim, 'XData', pw(1), 'YData', pw(2) - 0.02, 'ZData', pw(3), ...
            'MarkerSize', 12 + 14*rand, 'Visible', 'on');
        if strcmp(get(G.isaret(k), 'Visible'), 'off')
            kaynakSay = kaynakSay + 1;
        end
        set(G.isaret(k), 'Visible', 'on');
        set(G.kamIsaret(k), 'Visible', 'on');
    else
        set(G.kivilcim, 'Visible', 'off');
    end
    % Kamera aciksa gorus konisi gorunur; fotograf aninda beyaz flas.
    set(G.koni, 'Visible', acikKapali(s(C.kamera) > 0));
    if s(C.kamera) == 2
        set(G.koni, 'FaceColor', [1 1 1], 'FaceAlpha', 0.45);            % fotograf flasi
    else
        set(G.koni, 'FaceColor', [0.2 0.9 0.3], 'FaceAlpha', 0.18);
    end
    % --- Robot 3 kamera goruntusu ---
    % NEDEN: Kamera panelindeki goruntu, Robot 3'un ucundaki kameranin gercekten
    % gorecegi goruntu olsun diye panel kamerasini aracin konumuna (pk) ve bakis
    % yonune (zk) esitliyoruz. Fotograf aninda daha genis aci (80 derece).
    if s(C.kamera) > 0 && ~analizYapildi
        Tk = Ttaban{3} * getTransform(robot, s(C.q{3}), 'arac');
        pk = Tk(1:3,4)';  zk = Tk(1:3,3)';
        if s(C.kamera) == 2, va = 80; else, va = 55; end              % genis aci: genel fotograf
        set(G.kamAx, 'CameraPosition', pk, 'CameraTarget', pk + zk, ...
            'CameraUpVector', [0 0 1], 'CameraViewAngle', va);
        set(G.kamKapi, 'Visible', acikKapali(s(C.kapi) == 2));
        set(G.kamPanel, 'Visible', 'on');
        if s(C.kamera) == 2
            % Genel fotografi cek ve goruntu islemeyle analiz et
            set(G.kamPanel, 'Title', ' ROBOT 3 KAMERA - FOTOĞRAF ');
            drawnow;
            % Fotograf dogrudan kamera ekseninden alinir (ekran olcegi ve
            % pencere konumundan bagimsiz). Olmazsa ekran goruntusune duser.
            % NEDEN: Ilk surumde fotograf ekran goruntusunden kesiliyordu; Windows ekran
            % olceklendirmesi yuzunden yanlis bolge cekiliyordu. Simdi fotograf dogrudan
            % kamera ekseninden dosyaya aktariliyor; olmazsa eski yonteme donuluyor.
            try
                gecici = [tempname '.png'];
                exportgraphics(G.kamAx, gecici, 'Resolution', 150);
                foto = imread(gecici);
                delete(gecici);
            catch
                kare = getframe(fig, round(getpixelposition(G.kamAx, true)));
                foto = kare.cdata;
            end
            % Goruntu isleme: kapi var mi, kac kaynak var? Sonuc BASARILI ya da RED.
            KS = goruntu_1_kalite_analiz(foto, nKaynak);
            analizYapildi = true;  kaliteRed = ~KS.basarili;  kaliteMetin = KS.durum;
            set(G.kamPanel, 'Visible', 'off');
            set(G.analizPanel, 'Visible', 'on');
            % Analiz panelinde fotografi ve bulunan kaynak noktalarini (yesil halka) goster.
            cla(G.analizAx);  image(G.analizAx, KS.img);  axis(G.analizAx, 'image');  axis(G.analizAx, 'off');  hold(G.analizAx, 'on');
            if ~isempty(KS.merkez)
                plot(G.analizAx, KS.merkez(:,1), KS.merkez(:,2), 'o', 'MarkerSize', 14, ...
                     'LineWidth', 2, 'Color', [0.2 1 0.3]);
            end
            if KS.basarili, rk = [0.3 1 0.4]; else, rk = [1 0.3 0.3]; end
            set(G.analizYazi, 'String', KS.ozet, 'ForegroundColor', rk);
            set(G.okYazi, 'String', ['KALİTE KONTROL: ' KS.durum], 'Color', rk * 0.7);
            if kaliteRed
                % RED ise son fazin aciklamasi degisir: araba tamir hattina gonderilir.
                fazAdlari{8} = sprintf('KALİTE RED (%s) - araba tamir hattına gönderiliyor', KS.neden);
            end
            fprintf('Kalite analizi: %s\n', KS.ozet);
        end
    end
    set(G.okYazi, 'Visible', acikKapali(faz == 8), 'Position', [s(C.x) 0 2.45]);
    % --- guvenlik: operator, uyari alani, isik perdesi ---
    % GUVENLIK: guv = 0 normal, 1 yavas mod, 2 koruyucu durdurma.
    % Operatoru konumuna tasi ve yurudugu yone dondur.
    guv = round(s(C.guv));
    if s(C.opGor) > 0.5
        pOp = [s(C.opX) s(C.opY)];
        if all(isfinite(opOnce)) && norm(pOp - opOnce) > 1e-3
            opYaw = atan2(pOp(2) - opOnce(2), pOp(1) - opOnce(1));
        end
        opOnce = pOp;
        set(G.operator, 'Visible', 'on', 'Matrix', makehgtform('translate', [pOp 0], 'zrotate', opYaw));
    else
        set(G.operator, 'Visible', 'off');  opOnce = [NaN NaN];
    end
    % Uyari alanina girildiyse turuncu daireyi, perde kesildiyse kirmizi yanip
    % sonen perdeyi goster.
    set(G.uyariAlani, 'Visible', acikKapali(guv >= 1));
    if guv == 2
        set(E.perdeIsin, 'Color', [1 0 0], 'LineWidth', 3);
        set(E.perdeYuzey, 'Visible', acikKapali(mod(f, 6) < 3));   % yanip sonen ihlal uyarisi
    else
        set(E.perdeIsin, 'Color', [1 0.3 0.3], 'LineWidth', 0.8);
        set(E.perdeYuzey, 'Visible', 'off');
    end
    % Guvenlik durumu degistiyse isik kulelerinin yeniden boyanmasini tetikle.
    if guv ~= oncekiGuv
        aktifIst = -1;                       % isik kulelerini yeniden boya
        oncekiGuv = guv;
    end
    % --- isik kuleleri: calisan istasyon turuncu, digerleri yesil ---
    switch faz
        % Isik kuleleri: calisan istasyon turuncu, bosta olanlar yesil. Sadece degisiklik
        % oldugunda boyuyoruz (her karede boyamak gereksiz yere yavaslatir).
        case {2, 3}, yeniIst = 1;
        case 5,      yeniIst = 2;
        case 7,      yeniIst = 3;
        otherwise,   yeniIst = 0;
    end
    if yeniIst ~= aktifIst
        for i = 1:3
            set(E.isik(i).kirmizi, 'FaceColor', [0.30 0.04 0.04]);
            if i == yeniIst
                set(E.isik(i).yesil, 'FaceColor', [0.05 0.30 0.08]);
                set(E.isik(i).turuncu, 'FaceColor', [1.00 0.60 0.05]);
            else
                set(E.isik(i).yesil, 'FaceColor', [0.15 0.95 0.25]);
                set(E.isik(i).turuncu, 'FaceColor', [0.35 0.22 0.03]);
            end
        end
        aktifIst = yeniIst;
    end
    % Guvenlik olayi varsa Robot 2'nin kulesi turuncu (yavas) ya da kirmizi (dur).
    if guv >= 1
        set(E.isik(2).yesil, 'FaceColor', [0.05 0.30 0.08]);
        if guv == 1
            set(E.isik(2).turuncu, 'FaceColor', [1.00 0.60 0.05]);
            set(E.isik(2).kirmizi, 'FaceColor', [0.30 0.04 0.04]);
        else
            set(E.isik(2).turuncu, 'FaceColor', [0.35 0.22 0.03]);
            set(E.isik(2).kirmizi, 'FaceColor', [1.00 0.10 0.10]);
        end
    end
    if kaliteRed
        % Kalite RED ise 3. istasyonun kulesi kirmizi yanar.
        set(E.isik(3).kirmizi, 'FaceColor', [1.00 0.10 0.10]);
        set(E.isik(3).yesil,   'FaceColor', [0.05 0.30 0.08]);
        set(E.isik(3).turuncu, 'FaceColor', [0.35 0.22 0.03]);
    end
    % --- HUD ---
    % HUD metnini olustur: her satir hattin o anki bir bilgisini gosterir.
    if analizYapildi, kontrol = kaliteMetin;
    elseif faz < 7,   kontrol = 'Bekliyor';
    else,             kontrol = 'Taranıyor...';
    end
    if aktifIst > 0, qa = rad2deg(s(C.q{aktifIst})); aktifAd = sprintf('Robot %d', aktifIst);
    else, qa = nan(1,6); aktifAd = '-'; end
    hudSatir = { ...
        'OTOMOBİL MONTAJ HATTI', ayar.altBaslik, '------------------------------', ...
        sprintf('Zaman       : %6.2f s', (f-1)*dt), ...
        sprintf('Araba konumu: %6.2f m', s(C.x)), ...
        sprintf('Kapı        : %s', kapiDurumAd{s(C.kapi)+1}), ...
        sprintf('Punta kaynak: %d / %d', kaynakSay, nKaynak), ...
        sprintf('Kalite      : %s', kontrol), ...
        sprintf('Güvenlik    : %s', guvDurumAd{guv+1}), '------------------------------', ...
        sprintf('Aktif robot : %s', aktifAd), ...
        sprintf('q1..q3 (°)  : %5.0f %5.0f %5.0f', qa(1:3)), ...
        sprintf('q4..q6 (°)  : %5.0f %5.0f %5.0f', qa(4:6))};
    if isfield(ayar, 'ekBilgi') && ~isempty(ayar.ekBilgi)
        hudSatir = [hudSatir, {'------------------------------'}, ayar.ekBilgi(f, :)];
    end
    % Baslik: guvenlik olayi varsa uyari, yoksa o anki fazin aciklamasi.
    set(G.hud, 'String', hudSatir);
    if guv == 2
        title(ax, 'GÜVENLİK: Işık perdesi ihlal edildi - Robot 2 koruyucu durdurmada', 'FontSize', 14, 'Color', [0.8 0 0]);
    elseif guv == 1
        title(ax, 'GÜVENLİK: Operatör uyarı alanında - Robot 2 yavaşladı (%25 hız)', 'FontSize', 14, 'Color', [0.85 0.45 0]);
    else
        title(ax, fazAdlari{faz}, 'FontSize', 14, 'Color', [0.1 0.15 0.3]);
    end
    % Ekrani guncelle ve animasyonu gercek zamanla esitle: hesap hizli bittiyse
    % kalan sure kadar bekle. Video aciksa kareyi videoya yaz.
    drawnow limitrate;
    pause(max(0, (f-1)*dt - toc(t0)));
    if VIDEO_KAYDET, writeVideo(vw, getframe(fig)); end
end
% Video dosyasi ancak close ile tamamlanir.
if VIDEO_KAYDET, close(vw); fprintf('Video kaydedildi: %s\n', ayar.videoAdi); end

end

function v = acikKapali(b)
if b, v = 'on'; else, v = 'off'; end
end
