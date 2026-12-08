function h = cizim_3_ekstruzyon(ust, P, t1, t2, eksen, renk, yumusak)
% ==========================================================================
% DOSYA    : cizim_3_ekstruzyon.m
% GRUP     : CIZIM ARACLARI  (3/5)
% GOREVI   : 2B bir profili bir eksen boyunca uzatarak 3B parca yapar (araba, kapi, robot uzuvlari).
% KULLANAN : dunya_2_araba, dunya_3_kapi, robot_3_gorsel_olustur
% ==========================================================================
%CIZIM_3_EKSTRUZYON  2B profili (P: Nx2) bir eksen boyunca t1..t2 arasinda uzatir.
%   eksen = 'x' : profil (y,z) duzleminde      eksen = 'y' : profil (x,z) duzleminde
%   eksen = 'z' : profil (x,y) duzleminde
% NEDEN: Araba govdesi, kapi ve robot uzuvlari gibi karmasik sekilleri tek tek
% ucgenle cizmek yerine 2B bir profil cizip onu bir eksen boyunca uzatiyoruz
% (kurabiye kalibi gibi). Boylece bir SUV'u birkac satir koordinatla tarif edebildik.
sD = cizim_5_stil(renk, false);
if nargin < 7, yumusak = false; end
sE = cizim_5_stil(renk, yumusak);
% Profilin kose sayisi.
N = size(P, 1);
% Profilin hangi duzlemde oldugunu ve hangi eksen boyunca uzatilacagini secmek icin
% 2B (u, v) ve kalinlik t degerlerini 3B noktaya ceviren kucuk bir fonksiyon.
switch eksen
    case 'x', es = @(u, v, t) [t, u, v];
    case 'y', es = @(u, v, t) [u, t, v];
    otherwise, es = @(u, v, t) [u, v, t];
end
% Profilin iki kopyasi: biri t1'de, digeri t2'de.
V1 = es(P(:,1), P(:,2), t1 * ones(N, 1));
V2 = es(P(:,1), P(:,2), t2 * ones(N, 1));
% Yan yuzler: profilin her kenari iki kopya arasinda bir dortgen olusturur.
i1 = (1:N)';  i2 = [2:N 1]';
F = [i1, i2, i2 + N, i1 + N];
h = gobjects(1, 3);
h(1) = patch('Parent', ust, 'Vertices', [V1; V2], 'Faces', F, sE{:});
% On ve arka kapaklar icin profil ucgenlere bolunur. polyshape bazen zararsiz
% uyarilar verdigi icin uyarilari gecici olarak kapatiyoruz.
ws = warning('off', 'all');
tr = triangulation(polyshape(P(:,1), P(:,2)));
warning(ws);
% Ayni ucgenleri iki uca yerlestirip kapaklari ciziyoruz.
Q = tr.Points;  T = tr.ConnectivityList;  M = size(Q, 1);
h(2) = patch('Parent', ust, 'Vertices', es(Q(:,1), Q(:,2), t1 * ones(M, 1)), 'Faces', T, sD{:});
h(3) = patch('Parent', ust, 'Vertices', es(Q(:,1), Q(:,2), t2 * ones(M, 1)), 'Faces', T, sD{:});
end
