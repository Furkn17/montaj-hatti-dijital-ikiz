function h = cizim_1_kutu(ust, merkez, boyut, renk, kenar)
% ==========================================================================
% DOSYA    : cizim_1_kutu.m
% GRUP     : CIZIM ARACLARI  (1/5)
% GOREVI   : Dikdortgen kutu cizer (8 kose, 6 yuz).
% KULLANAN : dunya_*, robot_3_gorsel_olustur
% ==========================================================================
%CIZIM_1_KUTU  Merkezi ve boyutlari verilen dikdortgen prizma cizer.
% NEDEN: Fabrikadaki kutu seklindeki her parca (konveyor, kaide, dolap) icin
% ayni kodu tekrar yazmamak adina tek bir kutu cizme fonksiyonu yazdik.
sD = cizim_5_stil(renk, false);
% Kenar rengi verilmezse kenar cizgisi cizilmez.
if nargin < 5, kenar = 'none'; end
% Yarim boyutlar: kosegenler merkezden +-b kadar uzakta.
b = boyut(:)' / 2;
% 8 kose: birim kupun koseleri yarim boyutla carpilip merkeze tasinir.
V = [-1 -1 -1; 1 -1 -1; 1 1 -1; -1 1 -1; -1 -1 1; 1 -1 1; 1 1 1; -1 1 1] .* b + merkez(:)';
% 6 yuz: her satir bir yuzun hangi 4 koseden olustugunu soyler.
F = [1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8];
% patch kose ve yuz listesinden 3B yuzeyi cizer. 'ust' bir hgtransform ise
% kutu onunla birlikte hareket eder.
h = patch('Parent', ust, 'Vertices', V, 'Faces', F, sD{:}, 'EdgeColor', kenar);
end
