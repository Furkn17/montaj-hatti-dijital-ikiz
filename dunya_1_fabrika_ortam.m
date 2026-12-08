function E = dunya_1_fabrika_ortam(ax, P, Ttaban, robotAdlari)
% ==========================================================================
% DOSYA    : dunya_1_fabrika_ortam.m
% GRUP     : DUNYA  (1/6)
% GOREVI   : Fabrikanin sabit parcalarini cizer: zemin, konveyor, robot kaideleri, guvenlik citleri,
%            isik perdesi, kontrol dolaplari, isik kuleleri, kapi rafi, istasyon tabelalari.
% KULLANAN : dunya_6_sahne_oynat
% ==========================================================================
%DUNYA_1_FABRIKA_ORTAM  Zemin, konveyor, robot hucreleri, guvenlik citleri,
%   kontrol dolaplari, isik kuleleri, kapi rafi ve istasyon tabelalarini cizer.
%   E.isik(i) : i. istasyonun isik kulesi (yesil / turuncu / kirmizi lamba)

% NEDEN: Fabrikanin tum sabit parcalarini (hareket etmeyenler) tek bir fonksiyonda
% ciziyoruz. Hazir 3B model yok; her sey kutu, silindir ve cizgilerden olusuyor.
% Sari: endustride guvenlik ve yaya yolu rengi.
sari  = [0.98 0.78 0.05];
metal = [0.74 0.76 0.79];

%% Zemin (epoksi kaplama + 1 m izgara) ve yaya yolu cizgileri
% Zemin 20 m x 9 m. Uzerindeki 1 m'lik izgara mesafeleri gozle tahmin etmeyi
% kolaylastirir (istasyonlar 3, 7, 10 m'de). Sari cizgiler yaya yolunu gosterir.
zS = cizim_5_stil([0.58 0.60 0.62], false);
patch('Parent', ax, 'XData', [-4 16 16 -4], 'YData', [-4.5 -4.5 4.5 4.5], 'ZData', [0 0 0 0], ...
      zS{:}, 'SpecularStrength', 0.15);
for x = -4:16
    line(ax, [x x], [-4.5 4.5], [0.001 0.001], 'Color', [0.66 0.68 0.70], 'LineWidth', 0.5);
end
for y = -4.5:4.5
    line(ax, [-4 16], [y y], [0.001 0.001], 'Color', [0.66 0.68 0.70], 'LineWidth', 0.5);
end
for y = [-1.25 1.25]
    line(ax, [-4 16], [y y], [0.002 0.002], 'Color', sari, 'LineWidth', 3);
end

%% Konveyor (kizakli tasima hatti)
% NEDEN: Arabayi tasiyan konveyor. Gorsel bir parca; arabanin gercek hareketi
% Adim 1'de zaman cizelgesinden, Adim 2'de Simulink konveyor modelinden gelir.
cizim_1_kutu(ax, [6 0 0.11],  [19.5 2.0 0.22], [0.22 0.27 0.33]);
cizim_1_kutu(ax, [6 0 0.235], [19.5 1.9 0.03], [0.07 0.07 0.08]);
for s = [-1 1]
    cizim_1_kutu(ax, [6 s*1.02 0.24], [19.5 0.05 0.09], metal);
end
for x = -3:1:15                                   % tasima makaralari (gorsel)
    line(ax, [x x], [-0.95 0.95], [0.252 0.252], 'Color', [0.25 0.25 0.27], 'LineWidth', 1.5);
end

%% Robot kaideleri ve isimleri
for i = 1:3
    % Her robotun kaidesi: robotlar yere degil, isin yuksekligine gore secilmis
    % bir kaide uzerine oturur (kaide yuksekligi P.kaideZ).
    p = tform2trvec(Ttaban{i});  h = P.kaideZ(i);
    cizim_1_kutu(ax, [p(1) p(2) 0.02], [0.75 0.75 0.04], [0.45 0.46 0.48]);
    cizim_1_kutu(ax, [p(1) p(2) (h + 0.04)/2], [0.5 0.5 h - 0.04], [0.30 0.31 0.33]);
    text(ax, p(1), p(2) + sign(p(2)) * 1.05, 0.02, robotAdlari{i}, 'HorizontalAlignment', 'center', ...
         'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.12 0.12 0.14]);
end

%% Robot hucreleri: guvenlik citleri (kaynak hucresinde turuncu kaynak perdesi)
% NEDEN: Gercek fabrikalarda robot hucreleri citle cevrilir; insanin robota
% kazara yaklasmasini engeller. Kaynak hucresindeki turuncu panel kaynak
% kivilcimlarina karsi perdedir.
citCiz(ax, [1.4 -1.4; 1.4 -3.6; 4.6 -3.6; 4.6 -1.4],   [0.55 0.60 0.65], 0.10);
citCiz(ax, [5.6 -1.4; 5.6 -2.0], [0.95 0.45 0.05], 0.18);                 % bakim kapisi (y: -2.0 .. -3.0)
citCiz(ax, [5.6 -3.0; 5.6 -3.6; 8.5 -3.6; 8.5 -1.4], [0.95 0.45 0.05], 0.18);
% Bakim kapisinda isik perdesi (verici / alici direkleri + kizilotesi isinlar)
% NEDEN: Guvenlik senaryosu icin bakim kapisina isik perdesi koyduk. Operator bu
% kapidan gecerse Simulink'teki guvenlik denetleyicisi robotu durdurur.
% Iki direk verici ve alici, aradaki cizgiler kizilotesi isinlar.
for yp = [-2.0 -3.0]
    cizim_1_kutu(ax, [5.6 yp 0.95], [0.07 0.07 1.9], [0.12 0.12 0.12]);
    cizim_1_kutu(ax, [5.6 yp 1.92], [0.09 0.09 0.04], [0.98 0.78 0.05]);
end
zIsin = 0.25:0.2:1.75;
E.perdeIsin = gobjects(1, numel(zIsin));
for k = 1:numel(zIsin)
    E.perdeIsin(k) = line(ax, [5.6 5.6], [-2.0 -3.0], zIsin(k)*[1 1], 'Color', [1 0.3 0.3], 'LineWidth', 0.8);
end
% Perde kesildiginde kirmizi yanip sonen yuzey; normalde gizli.
E.perdeYuzey = patch('Parent', ax, 'XData', [5.6 5.6 5.6 5.6], 'YData', [-2.0 -3.0 -3.0 -2.0], ...
    'ZData', [0.1 0.1 1.85 1.85], 'FaceColor', [1 0 0], 'FaceAlpha', 0.35, 'EdgeColor', 'none', ...
    'FaceLighting', 'none', 'Visible', 'off');
citCiz(ax, [8.7 -1.4; 8.7 -3.6; 11.4 -3.6; 11.4 -1.4], [0.55 0.60 0.65], 0.10);

%% Kontrol dolaplari + isik kuleleri
% Her istasyonun kontrol dolabi ve isik kulesi. Isik kulesi istasyonun durumunu
% gosterir: yesil calisiyor, turuncu yavas mod, kirmizi RED / durdurma.
dolapXY = [4.15 -3.15; 8.05 -3.15; 11.0 -3.15];
for i = 1:3
    E.isik(i) = dolapCiz(ax, dolapXY(i,1), dolapXY(i,2));
end

%% Kapi rafi (iki kapilik)
mavi = [0.18 0.38 0.65];
% NEDEN: Robot 1'in kapiyi aldigi raf. Raf robota 15 cm yaklastirildi; ilk
% yerinde robotun erisim siniri kapiyi kaldirmaya yetmiyordu.
cizim_1_kutu(ax, [3 -2.55 0.03], [1.5 0.50 0.06], mavi);
for xr = [2.33 3.67]
    cizim_1_kutu(ax, [xr -2.55 0.68], [0.06 0.06 1.30], mavi);
end
cizim_1_kutu(ax, [3 -2.55 0.465], [1.5 0.45 0.04], mavi);
cizim_1_kutu(ax, [3 -2.55 1.33],  [1.4 0.05 0.04], mavi);

%% Istasyon tabelalari (tavandan asili)
% Istasyon tabelalari: izleyicinin hangi istasyonda ne yapildigini anlamasi icin.
istAd = {'İSTASYON 1  |  KAPI MONTAJI', 'İSTASYON 2  |  PUNTA KAYNAK', 'İSTASYON 3  |  KALİTE KONTROL'};
for i = 1:3
    x = P.istasyonX(i);
    cizim_1_kutu(ax, [x 0 3.05], [2.6 0.05 0.34], [0.08 0.20 0.40]);
    for xs = x + [-1.1 1.1]
        line(ax, [xs xs], [0 0], [3.22 3.50], 'Color', [0.3 0.3 0.3], 'LineWidth', 1);
    end
    text(ax, x, -0.06, 3.05, istAd{i}, 'HorizontalAlignment', 'center', 'FontSize', 10, ...
         'FontWeight', 'bold', 'Color', 'w');
end
end

%% ---------------------------------------------------------------------
function citCiz(ax, yol, panelRenk, alfa)
% Eksene paralel parcalardan olusan guvenlik citi: direkler + seffaf panel + ust ray
sari = [0.98 0.78 0.05];
% NEDEN: Ayni cit kodunu her hucre icin tekrar yazmamak icin yardimci fonksiyon.
% Verilen kose noktalari arasinda her 1 m'ye bir direk, aralara yari saydam
% panel ve en uste bir ray cizer.
for k = 1:size(yol, 1) - 1
    p1 = yol(k,:);  p2 = yol(k+1,:);  L = norm(p2 - p1);
    n = max(1, ceil(L / 1.0));
    for j = 0:n
        p = p1 + (p2 - p1) * j / n;
        cizim_1_kutu(ax, [p 0.9], [0.05 0.05 1.8], sari);
    end
    patch('Parent', ax, 'XData', [p1(1) p2(1) p2(1) p1(1)], 'YData', [p1(2) p2(2) p2(2) p1(2)], ...
          'ZData', [0.10 0.10 1.70 1.70], 'FaceColor', panelRenk, 'FaceAlpha', alfa, ...
          'EdgeColor', [0.35 0.35 0.35], 'FaceLighting', 'none');
    m = (p1 + p2) / 2;  d = abs(p2 - p1);
    cizim_1_kutu(ax, [m 1.78], [max(d(1), 0.04) max(d(2), 0.04) 0.04], sari);
end
end

function I = dolapCiz(ax, x, y)
% Robot kontrol dolabi: ekran, acil stop butonu ve 3 renkli isik kulesi
% Dolabin on yuzu (ekran ve acil stop butonu) konveyore baksin.
sgn = -sign(y);                                   % on yuzu konveyore baksin
metal = [0.74 0.76 0.79];
cizim_1_kutu(ax, [x y 0.65], [0.60 0.40 1.30], [0.82 0.83 0.85]);
cizim_1_kutu(ax, [x y + sgn*0.203 0.98], [0.34 0.01 0.24], [0.10 0.35 0.65]);   % ekran
cizim_2_silindir(ax, [x+0.18 y + sgn*0.20 0.70], [x+0.18 y + sgn*0.23 0.70], 0.035, 0.03, [0.85 0.05 0.05], 16);
cizim_2_silindir(ax, [x y 1.30], [x y 1.45], 0.015, 0.015, metal, 12);
% Isik kulesinin uc lambasi geri dondurulur; sahne oynatici rengini
% istasyonun durumuna gore yakip sondurur.
I.yesil   = cizim_2_silindir(ax, [x y 1.45], [x y 1.55], 0.045, 0.045, [0.05 0.30 0.08], 20);
I.turuncu = cizim_2_silindir(ax, [x y 1.55], [x y 1.65], 0.045, 0.045, [0.35 0.22 0.03], 20);
I.kirmizi = cizim_2_silindir(ax, [x y 1.65], [x y 1.75], 0.045, 0.045, [0.30 0.04 0.04], 20);
cizim_2_silindir(ax, [x y 1.75], [x y 1.77], 0.045, 0.035, [0.1 0.1 0.1], 20);
end
