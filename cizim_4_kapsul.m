function P = cizim_4_kapsul(c1, r1, c2, r2, n)
% ==========================================================================
% DOSYA    : cizim_4_kapsul.m
% GRUP     : CIZIM ARACLARI  (4/5)
% GOREVI   : Iki ucu yuvarlak 2B profil uretir (robot uzuvlarinin yan sekli).
% KULLANAN : robot_3_gorsel_olustur
% ==========================================================================
%CIZIM_4_KAPSUL  Iki daireyi saran (konveks zarf) 2B profil: robot kolu yan profili.
% NEDEN: Robot uzuvlarinin yan profili iki ucu yuvarlak bir sekil olsun diye
% iki daireyi saran en kucuk kapali egriyi (konveks zarf) hesapliyoruz.
% n verilmezse daire 40 noktayla cizilir.
if nargin < 5, n = 40; end
% Iki dairenin uzerindeki noktalari uret (son nokta ilk noktanin tekrari oldugu icin atilir).
t = linspace(0, 2*pi, n+1)';  t(end) = [];
X = [c1(1) + r1*cos(t), c1(2) + r1*sin(t); c2(1) + r2*cos(t), c2(2) + r2*sin(t)];
% convhull bu noktalari saran disi siniri bulur; sonuc yuvarlak uclu kol profili olur.
k = convhull(X(:,1), X(:,2));  k(end) = [];
P = X(k, :);
end
