function K = kalite_analiz(img, beklenenKaynak)
%KALITE_ANALIZ  Robot 3 kamerasinin fotografindan kapi ve punta kaynak kontrolu.
%
%   Adimlar (Image Processing Toolbox):
%   1) RGB -> HSV donusumu. Govde/kapi boyasi mavi: H 0.52-0.70, S > 0.35.
%   2) Kapi var mi? Goruntunun ortasindaki bolgede (kapinin oldugu yer)
%      mavi piksel orani %30'un ustundeyse kapi takili; kapi yoksa burada
%      koyu gri kapi boslugu gorunur.
%   3) Kaynak noktalari: mavi govdenin icindeki (imfill ile doldurulmus)
%      koyu, kucuk, yuvarlak lekeler. Baglantili bilesen analizi
%      (bwconncomp + regionprops) ile alan ve sekil filtresinden gecenler sayilir.
%   4) Karar: kapi var VE kaynak sayisi >= beklenen  ->  BASARILI, aksi halde RED.

% Goruntu sabit genislige (480 piksel) getirilir: boyut esikleri her
% ekran/cozunurlukte ayni anlama gelir.
img = imresize(img, [NaN 480]);
I = im2double(img);
hsv = rgb2hsv(I);
H = hsv(:,:,1);  S = hsv(:,:,2);  V = hsv(:,:,3);
[h, w] = size(H);

% 1) Mavi boya maskesi
mavi = H > 0.52 & H < 0.70 & S > 0.35 & V > 0.12;
mavi = bwareaopen(mavi, 200);                       % kucuk gurultuyu at

% 2) Kapi kontrolu (merkez bolge)
roi = false(h, w);
roi(round(0.35*h):round(0.75*h), round(0.30*w):round(0.70*w)) = true;
K.maviOran = nnz(mavi & roi) / nnz(roi);
K.kapiVar = K.maviOran > 0.30;

% 3) Kaynak noktasi tespiti
govde = imfill(mavi, 'holes');                       % delikler (cam, kaynak izi) dahil govde
aday  = govde & ~mavi & V < 0.5;                     % govde icindeki koyu, mavi olmayan pikseller
cc = bwconncomp(aday);
st = regionprops(cc, 'Area', 'Centroid', 'Eccentricity');
if isempty(st)
    sec = false(0, 1);  K.merkez = zeros(0, 2);
else
    alan = [st.Area];  ecc = [st.Eccentricity];
    sec = alan >= 6 & alan <= 400 & ecc < 0.9;       % kucuk ve yuvarlak: kaynak izi
    K.merkez = reshape([st(sec).Centroid], 2, [])';
end
K.kaynakSay = nnz(sec);
K.beklenen = beklenenKaynak;

% 4) Karar
K.basarili = K.kapiVar && K.kaynakSay >= beklenenKaynak;
if ~K.kapiVar
    K.neden = 'kapı yok';
elseif K.kaynakSay < beklenenKaynak
    K.neden = sprintf('%d kaynak eksik', beklenenKaynak - K.kaynakSay);
else
    K.neden = '';
end
if K.basarili, K.durum = 'BAŞARILI'; else, K.durum = ['RED - ' K.neden]; end
if K.kapiVar, kapiYazi = 'VAR'; else, kapiYazi = 'YOK'; end
K.ozet = sprintf('Kapı: %s  |  Kaynak: %d/%d  |  %s', kapiYazi, K.kaynakSay, beklenenKaynak, K.durum);
K.img = img;
K.mavi = mavi;
end
