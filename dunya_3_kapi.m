function K = dunya_3_kapi(ax, renk)
% ==========================================================================
% DOSYA    : dunya_3_kapi.m
% GRUP     : DUNYA  (3/6)
% GOREVI   : Robot 1'in tasiyip taktigi kapiyi ayri bir nesne olarak cizer.
% KULLANAN : dunya_6_sahne_oynat
% ==========================================================================
%DUNYA_3_KAPI  Kapiyi kendi cercevesinde cizer (orijin = ust kenarin ortasi).
% NEDEN: Robotun tasiyacagi kapiyi arabadan bagimsiz bir nesne olarak ciziyoruz.
% Boylece kapi once rafta, sonra robotun elinde, en son arabada durabilir.
[kapi, cam, ustZ] = dunya_4_kapi_profili();
% Kapinin butun parcalari bu kabin icinde; kapiyi tasimak icin sadece bu kabin
% matrisini degistirmek yeter. Orijin ust kenarin ortasi, yani robotun tuttugu nokta.
K = hgtransform('Parent', ax);
% 2B kapi profilini 3 cm kalinliga uzatarak sac paneli olusturuyoruz.
cizim_3_ekstruzyon(K, [kapi(:,1) kapi(:,2) - ustZ], -0.015, 0.015, 'y', renk, false);
% Kapi cami: koyu ve parlak, kapinin iki yuzune de yapistirilir.
camS = cizim_5_stil([0.10 0.14 0.20], false);
for yy = [-0.0165 0.0165]
    patch('Parent', K, 'XData', cam(:,1), 'YData', yy * ones(size(cam,1), 1), ...
          'ZData', cam(:,2) - ustZ, camS{:}, 'SpecularStrength', 0.9);
end
% Kapi kolu. Kalite kontrolde kaynak sanilmamasi gereken parcalardan biri.
cizim_1_kutu(K, [0.30 -0.021 0.95 - ustZ], [0.16 0.012 0.03], [0.75 0.77 0.80]);   % kapi kolu
end
