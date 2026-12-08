function K = kapi_olustur(ax, renk)
%KAPI_OLUSTUR  Kapiyi kendi cercevesinde cizer (orijin = ust kenarin ortasi).
% NEDEN: Robotun tasiyacagi kapiyi arabadan bagimsiz bir nesne olarak ciziyoruz.
% Boylece kapi once rafta, sonra robotun elinde, en son arabada durabilir.
[kapi, cam, ustZ] = kapi_profili();
% Kapinin butun parcalari bu kabin icinde; kapiyi tasimak icin sadece bu kabin
% matrisini degistirmek yeter. Orijin ust kenarin ortasi, yani robotun tuttugu nokta.
K = hgtransform('Parent', ax);
% 2B kapi profilini 3 cm kalinliga uzatarak sac paneli olusturuyoruz.
mesh_ekstruzyon(K, [kapi(:,1) kapi(:,2) - ustZ], -0.015, 0.015, 'y', renk, false);
% Kapi cami: koyu ve parlak, kapinin iki yuzune de yapistirilir.
camS = mesh_stil([0.10 0.14 0.20], false);
for yy = [-0.0165 0.0165]
    patch('Parent', K, 'XData', cam(:,1), 'YData', yy * ones(size(cam,1), 1), ...
          'ZData', cam(:,2) - ustZ, camS{:}, 'SpecularStrength', 0.9);
end
% Kapi kolu. Kalite kontrolde kaynak sanilmamasi gereken parcalardan biri.
mesh_kutu(K, [0.30 -0.021 0.95 - ustZ], [0.16 0.012 0.03], [0.75 0.77 0.80]);   % kapi kolu
end
