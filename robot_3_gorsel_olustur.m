function g = robot_3_gorsel_olustur(ax, Ttaban, dh, tema)
% ==========================================================================
% DOSYA    : robot_3_gorsel_olustur.m
% GRUP     : ROBOT  (3/5)
% GOREVI   : Robotun detayli 3B govdesini (6 uzuv, motorlar, taban) cizer.
% KULLANAN : dunya_6_sahne_oynat, robot_5_onizleme
% ==========================================================================
%ROBOT_3_GORSEL_OLUSTUR  6 eksenli robotun detayli 3B govdesini olusturur.
%
%   Her uzuv (link i), kendi "eklem cercevesinde" cizilir:
%       L_i = T_(i-1) * Rz(q_i)
%   Bu cercevede eklem i ekseni = z ekseni, bir sonraki cerceve ise
%   standart DH'ye gore (a_i, 0, d_i) noktasindadir. Boylece her parca
%   gercek kinematikle birebir uyumlu hareket eder.
%
%   tema: .ana (govde), .vurgu (kapak/motor), .metal, .koyu  (RGB)

% Renk temasi verilmezse varsayilan endustriyel robot renkleri: koyu gri govde,
% kirmizi motor kapaklari.
if nargin < 4 || isempty(tema)
    tema.ana   = [0.24 0.25 0.27];
    tema.vurgu = [0.78 0.07 0.10];
    tema.metal = [0.74 0.76 0.79];
    tema.koyu  = [0.08 0.08 0.09];
end
% NEDEN: Parca olculerini DH tablosundan aliyoruz. Boylece DH tablosu degisirse
% cizim de kendiliginden uyar; ekrandaki robot hep hesaptaki robotla ayni olur.
a1 = dh(1,1);  d1 = dh(1,3);  a2 = dh(2,1);  a3 = dh(3,1);  d4 = dh(4,3);  d6 = dh(6,3);

% NEDEN: Her uzvu kendi eklem cercevesinde ciziyoruz (eklem ekseni = z).
% Dinv, DH cercevesinden bu cizim cercevesine gecis matrisi; robot_4_gorsel_guncelle
% her karede T_i * Dinv_i ile uzvu dogru yere koyar.
g.Dinv = cell(1, 6);
for i = 1:6
    g.Dinv{i} = inv(trvec2tform([0 0 dh(i,3)]) * trvec2tform([dh(i,1) 0 0]) * axang2tform([1 0 0 dh(i,2)]));
end
% Kap yapisi: taban -> 6 uzuv -> arac. Her biri bir hgtransform; hareket icin
% sadece matrisleri degistirmek yeterli, yeniden cizim gerekmez.
g.tab  = hgtransform('Parent', ax, 'Matrix', Ttaban);
g.L    = gobjects(1, 6);
for i = 1:6, g.L(i) = hgtransform('Parent', g.tab); end
g.arac = hgtransform('Parent', g.tab);

%% Sabit taban (donmez)
% Sabit taban: yere civatali, donmeyen kisim.
cizim_2_silindir(g.tab, [0 0 0],     [0 0 0.025], 0.25, 0.25, tema.koyu);
cizim_2_silindir(g.tab, [0 0 0.025], [0 0 0.11],  0.22, 0.20, tema.vurgu);
for k = 0:7                                   % baglanti civatalari
    p = 0.235 * [cos(k*pi/4) sin(k*pi/4)];
    cizim_2_silindir(g.tab, [p 0.025], [p 0.04], 0.012, 0.012, tema.metal, 10);
end

%% Uzuv 1 - doner tabla + omuz kolonu (eksen: dikey)
L = g.L(1);
% Uzuv 1: dikey eksende donen tabla ve omuz kolonu. cizim_4_kapsul ile yuvarlak uclu
% bir yan profil cizip ekstruzyonla kalinlik veriyoruz.
cizim_2_silindir(L, [0 0 0.11], [0 0 0.20], 0.19, 0.18, tema.ana);
cizim_2_silindir(L, [0 0 0.20], [0 0 0.215], 0.17, 0.16, tema.metal);
cizim_3_ekstruzyon(L, cizim_4_kapsul([0 0.24], 0.16, [a1 d1], 0.14), -0.13, 0.13, 'y', tema.ana, true);
cizim_2_silindir(L, [a1 -0.20 d1], [a1 0.20 d1], 0.13, 0.13, tema.ana);          % omuz motor yuvasi
cizim_2_silindir(L, [a1 0.20 d1],  [a1 0.235 d1], 0.11, 0.09, tema.vurgu);
cizim_2_silindir(L, [a1 -0.20 d1], [a1 -0.235 d1], 0.11, 0.09, tema.vurgu);
cizim_2_silindir(L, [-0.15 0 0.21], [-0.15 0 0.40], 0.07, 0.07, tema.ana);       % eksen 1 motoru
cizim_2_silindir(L, [-0.15 0 0.40], [-0.15 0 0.43], 0.06, 0.05, tema.vurgu);

%% Uzuv 2 - ust kol (eksen 2 = z, kol x yonunde a2 uzunlugunda)
L = g.L(2);
% Uzuv 2: ust kol. Uzunlugu DH'deki a2 = 0.60 m; yan kapaklar gercek robotlardaki
% motor ve kablo kapaklarini taklit eder.
cizim_3_ekstruzyon(L, cizim_4_kapsul([0 0], 0.13, [a2 0], 0.10), -0.085, 0.085, 'z', tema.ana, true);
Pk = cizim_4_kapsul([0.12 0], 0.075, [a2-0.10 0], 0.055);
cizim_3_ekstruzyon(L, Pk,  0.085,  0.097, 'z', tema.vurgu, true);               % yan kapaklar
cizim_3_ekstruzyon(L, Pk, -0.097, -0.085, 'z', tema.vurgu, true);
cizim_2_silindir(L, [a2 0 -0.12], [a2 0 0.12], 0.105, 0.105, tema.ana);          % dirsek yuvasi
cizim_2_silindir(L, [a2 0 0.12],  [a2 0 0.14],  0.09, 0.075, tema.vurgu);
cizim_2_silindir(L, [a2 0 -0.12], [a2 0 -0.14], 0.09, 0.075, tema.vurgu);

%% Uzuv 3 - dirsek govdesi (on kol -y yonunde baslar)
L = g.L(3);
% Uzuv 3: dirsek. On kol ve bilek motorlari buraya oturur.
cizim_3_ekstruzyon(L, cizim_4_kapsul([0 0], 0.10, [a3 -0.04], 0.095), -0.10, 0.10, 'z', tema.ana, true);
cizim_2_silindir(L, [a3 0.14 0], [a3 -0.12 0], 0.09, 0.09, tema.ana);           % on kol kok yuvasi
cizim_2_silindir(L, [a3 0.14 0], [a3 0.25 0], 0.075, 0.075, tema.ana);          % bilek motorlari
cizim_2_silindir(L, [a3 0.25 0], [a3 0.275 0], 0.065, 0.05, tema.vurgu);

%% Uzuv 4 - on kol (eksen 4 = on kol ekseni z)
L = g.L(4);
% Uzuv 4: on kol. Uzunlugu DH'deki d4 = 0.62 m; ucundaki catal bilegi tasir.
cizim_2_silindir(L, [0 0 0.12], [0 0 0.16], 0.088, 0.088, tema.vurgu);
cizim_2_silindir(L, [0 0 0.16], [0 0 d4-0.14], 0.078, 0.062, tema.ana);
cizim_1_kutu(L, [0 0 d4-0.13], [0.11 0.17 0.04], tema.ana);
Pc = cizim_4_kapsul([0 d4-0.12], 0.05, [0 d4], 0.05);                          % bilek catali
cizim_3_ekstruzyon(L, Pc,  0.055,  0.08, 'y', tema.ana, true);
cizim_3_ekstruzyon(L, Pc, -0.08, -0.055, 'y', tema.ana, true);
cizim_2_silindir(L, [0  0.08 d4], [0  0.095 d4], 0.04, 0.034, tema.vurgu);
cizim_2_silindir(L, [0 -0.08 d4], [0 -0.095 d4], 0.04, 0.034, tema.vurgu);

%% Uzuv 5 - bilek mafsali (eksen 5 = z, flans -y yonunde)
L = g.L(5);
% Uzuv 5: bilek mafsali (egilme ekseni).
cizim_2_silindir(L, [0 0 -0.052], [0 0 0.052], 0.05, 0.05, tema.ana);
cizim_2_silindir(L, [0 0 0], [0 -0.07 0], 0.045, 0.042, tema.ana);

%% Uzuv 6 - flans (eksen 6 = z)
L = g.L(6);
% Uzuv 6: flans. Uc arac (tutucu, kaynak tabancasi, kamera) buraya baglanir.
cizim_2_silindir(L, [0 0 0.06], [0 0 d6-0.015], 0.04, 0.04, tema.ana);
cizim_2_silindir(L, [0 0 d6-0.015], [0 0 d6], 0.055, 0.055, tema.metal);
end
