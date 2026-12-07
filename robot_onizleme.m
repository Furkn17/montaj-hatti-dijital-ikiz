%% ROBOT ONIZLEME - Tek robotu yakindan inceleme (rapor ekran goruntuleri icin)
% Robotu kaidesiyle birlikte cizer ve 6 eklemi sirayla hareket ettirir.
% Boylece her eklemin nerede oldugunu ve nasil dondugunu gorebilirsin.
clear; clc; close all;

[robot, dh] = robot_olustur();
fig = figure('Name', 'Robot önizleme', 'Color', [0.93 0.94 0.96], 'Position', [100 60 950 850]);
ax = axes('Parent', fig); hold(ax, 'on'); axis(ax, 'equal'); axis(ax, 'off');
xlim(ax, [-1.3 1.6]); ylim(ax, [-1.3 1.3]); zlim(ax, [-0.31 1.9]);
view(ax, -38, 18);

zS = mesh_stil([0.62 0.64 0.66], false);
patch('Parent', ax, 'XData', [-1.3 1.6 1.6 -1.3], 'YData', [-1.3 -1.3 1.3 1.3], ...
      'ZData', -0.30*ones(1,4), zS{:});
mesh_kutu(ax, [0 0 -0.15], [0.5 0.5 0.3], [0.30 0.31 0.33]);
g = robot_gorsel_olustur(ax, eye(4), dh, []);
mesh_silindir(g.arac, [0 0 -0.15], [0 0 -0.135], 0.055, 0.055, [0.74 0.76 0.79]);
mesh_kutu(g.arac, [0 0 -0.105], [0.09 0.22 0.06], [0.24 0.25 0.27]);
light(ax, 'Position', [3 -5 6], 'Style', 'infinite');
light(ax, 'Position', [-3 4 4], 'Style', 'infinite', 'Color', [0.45 0.48 0.55]);

% Baslangic: ust kol dik, on kol yatay
qHazir = deg2rad([0 90 0 0 -90 0]);
genlik = deg2rad([60 35 40 90 60 120]);   % her eklemin salinim genligi
robot_gorsel_guncelle(robot, g, qHazir);
title(ax, 'Kendi tasarımımız: 6 eksenli endüstriyel robot', 'FontSize', 14);
pause(1);
for j = 1:6
    for t = linspace(0, 2*pi, 60)
        q = qHazir;
        q(j) = q(j) + genlik(j) * sin(t);
        robot_gorsel_guncelle(robot, g, q);
        title(ax, sprintf('Eklem %d hareket ediyor  (q%d = %5.1f°)', j, j, rad2deg(q(j))), 'FontSize', 14);
        drawnow;
        pause(0.03);
    end
end
robot_gorsel_guncelle(robot, g, qHazir);
title(ax, 'Kendi tasarımımız: 6 eksenli endüstriyel robot', 'FontSize', 14);
