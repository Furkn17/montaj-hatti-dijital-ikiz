function h = cizim_2_silindir(ust, p1, p2, r1, r2, renk, n)
% ==========================================================================
% DOSYA    : cizim_2_silindir.m
% GRUP     : CIZIM ARACLARI  (2/5)
% GOREVI   : Iki nokta arasinda silindir ya da koni cizer.
% KULLANAN : dunya_*, robot_3_gorsel_olustur
% ==========================================================================
%CIZIM_2_SILINDIR  p1'den p2'ye uzanan, kapakli (istenirse konik) silindir cizer.
%   r1: p1 tarafindaki yaricap, r2: p2 tarafindaki yaricap.
% NEDEN: Eklem motorlari, isik kuleleri, tekerlekler ve operatorun kol/bacaklari
% icin tek bir silindir fonksiyonu. Iki uc yaricapi farkli verilirse koni olur.
sY = cizim_5_stil(renk, true);  sD = cizim_5_stil(renk, false);
% Silindir cevresi kac noktayla cizilsin; fazlasi daha yuvarlak ama daha yavas.
if nargin < 7, n = 32; end
p1 = p1(:)';  p2 = p2(:)';
% Silindirin ekseni p1'den p2'ye giden birim vektor.
v = p2 - p1;  L = norm(v);  z = v / L;
% Eksene dik iki birim vektor (x, y) bulmak icin eksene paralel olmayan
% yardimci bir vektor seciyoruz, sonra capraz carpim aliyoruz.
if abs(z(1)) < 0.9, t = [1 0 0]; else, t = [0 1 0]; end
x = cross(t, z);  x = x / norm(x);  y = cross(z, x);
% Iki uctaki daireler: merkez + yaricap * (cos*x + sin*y).
th = linspace(0, 2*pi, n+1)';
A = p1 + r1 * (cos(th) * x + sin(th) * y);
B = p2 + r2 * (cos(th) * x + sin(th) * y);
h = gobjects(1, 3);
% Yan yuzey iki daire arasina gerilen bir yuzey olarak cizilir.
h(1) = surface('Parent', ust, 'XData', [A(:,1)'; B(:,1)'], 'YData', [A(:,2)'; B(:,2)'], ...
               'ZData', [A(:,3)'; B(:,3)'], sY{:});
% Iki uc kapak; silindir icinin bos gorunmemesi icin.
h(2) = patch('Parent', ust, 'XData', A(1:n,1), 'YData', A(1:n,2), 'ZData', A(1:n,3), sD{:});
h(3) = patch('Parent', ust, 'XData', B(1:n,1), 'YData', B(1:n,2), 'ZData', B(1:n,3), sD{:});
end
