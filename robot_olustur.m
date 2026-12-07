function [robot, dh] = robot_olustur(yuk)
%ROBOT_OLUSTUR  6 eksenli endustriyel robot kolunu sifirdan olusturur.
%
%   [robot, dh] = robot_olustur() bir rigidBodyTree nesnesi ve DH tablosunu dondurur.
%   [robot, dh] = robot_olustur(yuk) uca bir yuk (orn. tasinan kapi) ekler:
%       yuk.kutle (kg), yuk.km (arac cercevesinde kutle merkezi, m),
%       yuk.atalet ([Ixx Iyy Izz Iyz Ixz Ixy], arac cercevesi orijinine gore)
%   Robot; 6 doner (revolute) eklem + uca sabitlenmis bir "arac" (tool)
%   govdesinden olusur. Geometri standart Denavit-Hartenberg (DH)
%   parametreleriyle tanimlanir.
%
%   DH tablosu (her satir bir eklem):  [ a   alpha   d   theta ]
%     a     : x ekseni boyunca uzunluk (m)
%     alpha : x ekseni etrafinda burulma acisi (rad)
%     d     : z ekseni boyunca kaydirma (m)
%     theta : eklem acisi (doner eklemde degisken, burada 0 yazilir)
%
%   Ayni robot, fabrikadaki 3 istasyonda (montaj, kaynak, kontrol)
%   kullanilir; sadece tabanlari ve uc araclari farklidir.

dh = [ 0.15   pi/2   0.45   0 ;   % Eklem 1 - taban donusu (bel)
       0.60   0      0      0 ;   % Eklem 2 - omuz
       0.12   pi/2   0      0 ;   % Eklem 3 - dirsek
       0     -pi/2   0.62   0 ;   % Eklem 4 - on kol donusu
       0      pi/2   0      0 ;   % Eklem 5 - bilek egilmesi
       0      0      0.12   0 ];  % Eklem 6 - flans donusu

% Eklem sinirlari (rad). Donme eklemleri (1, 4, 6) +-360 derece donebilir;
% boylece ters kinematik bilegi ters cevirmek zorunda kalmaz.
limitler = [ -2*pi 2*pi ; -pi pi ; -pi pi ; -2*pi 2*pi ; -pi pi ; -2*pi 2*pi ];

% Uzuv kutleleri (kg) ve kutle merkezleri (her uzvun kendi DH cercevesinde, m)
% Toplam ~67 kg: 1.5 m erisimli orta sinif endustriyel robot mertebesi
kutleler = [ 25  20  12  6  3  1 ];
km = [ -0.15 -0.20  0 ;    % uzuv 1: omuz kolonu, cercevenin arkasi/alti
       -0.30  0     0 ;    % uzuv 2: ust kolun ortasi
       -0.06  0     0 ;    % uzuv 3: dirsek
        0     0.31  0 ;    % uzuv 4: on kolun ortasi
        0     0     0 ;    % uzuv 5: bilek
        0     0    -0.06]; % uzuv 6: flans

robot = rigidBodyTree('DataFormat', 'row', 'MaxNumBodies', 8);
robot.Gravity = [0 0 -9.81];

ust = robot.BaseName;
for i = 1:6
    govde = rigidBody(sprintf('link%d', i));
    eklem = rigidBodyJoint(sprintf('eklem%d', i), 'revolute');
    setFixedTransform(eklem, dh(i,:), 'dh');
    eklem.PositionLimits = limitler(i,:);
    govde.Joint = eklem;
    govde.Mass = kutleler(i);
    govde.CenterOfMass = km(i,:);
    % Atalet (cerceve orijinine gore): kendi atalet + paralel eksen terimi
    Ikm = kutleler(i) * 0.02 * [1 1 1];
    c = km(i,:);
    govde.Inertia = [Ikm(1) + kutleler(i)*(c(2)^2 + c(3)^2), ...
                     Ikm(2) + kutleler(i)*(c(1)^2 + c(3)^2), ...
                     Ikm(3) + kutleler(i)*(c(1)^2 + c(2)^2), ...
                     -kutleler(i)*c(2)*c(3), -kutleler(i)*c(1)*c(3), -kutleler(i)*c(1)*c(2)];
    addBody(robot, govde, ust);
    ust = govde.Name;
end

% Uc arac (tutucu / kaynak torcu / kamera) - flansin 15 cm ilerisi
arac = rigidBody('arac');
aracEklem = rigidBodyJoint('arac_eklem', 'fixed');
setFixedTransform(aracEklem, trvec2tform([0 0 0.15]));
arac.Joint = aracEklem;
arac.Mass = 0.5;
arac.Inertia = 0.5 * [0.005 0.005 0.005 0 0 0];
if nargin >= 1 && ~isempty(yuk)
    mT = arac.Mass + yuk.kutle;
    arac.CenterOfMass = yuk.kutle * yuk.km / mT;
    arac.Inertia = arac.Inertia + yuk.atalet;
    arac.Mass = mT;
end
addBody(robot, arac, ust);
end
