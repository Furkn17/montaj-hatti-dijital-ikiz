function [bos, yuklu, yuk] = robot_modelleri()
%ROBOT_MODELLERI  Dinamik icin iki robot modeli: bos ve kapi tasirken (yuklu).
%   Kapi: 15 kg, ~1.1 m x 1.0 m x 0.03 m sac panel. Tutucu kapiyi ust
%   kenarindan tuttugu icin kapi aracin ~0.43 m "altinda" (arac z yonunde) asili.
% NEDEN: Robot kapiyi tutarken kutlesi ve atalet dagilimi degisir. Dinamik ve
% kontrolcu dogru hesap yapsin diye 'bos' ve 'kapiyi tasiyan' iki ayri model kuruyoruz.
yuk.kutle = 15;
% Kapinin agirlik merkezi tutucunun 0.43 m altinda, cunku ust kenarindan tutuluyor.
yuk.km    = [0 0 0.43];
% Ince dikdortgen plakanin atalet formulu: m/12 * (a^2 + b^2).
Ikm = yuk.kutle / 12 * [1.0^2 + 0.03^2, 1.1^2 + 1.0^2, 1.1^2 + 0.03^2];   % ince plaka
% Paralel eksen teoremi: atalet agirlik merkezinden tutma noktasina tasinir (+ m*z^2).
z = yuk.km(3);
yuk.atalet = [Ikm(1) + yuk.kutle*z^2, Ikm(2) + yuk.kutle*z^2, Ikm(3), 0, 0, 0];
% Ayni robot tanimindan iki model: biri yuksuz, biri ucunda 15 kg kapiyla.
bos   = robot_olustur();
yuklu = robot_olustur(yuk);
end
