function s = cizim_5_stil(renk, yumusak)
% ==========================================================================
% DOSYA    : cizim_5_stil.m
% GRUP     : CIZIM ARACLARI  (5/5)
% GOREVI   : Tum 3B parcalara ortak renk, isik ve parlaklik ayari.
% KULLANAN : Tum cizim_* ve dunya_* dosyalari
% ==========================================================================
%CIZIM_5_STIL  Tum 3B parcalar icin ortak malzeme / isik ayarlari.
% NEDEN: Butun 3B parcalarin isik ve malzeme ayarlari ayni olsun, sahne
% tutarli gorunsun diye bu ayarlari tek bir fonksiyonda topladik.
if nargin < 2, yumusak = true; end
% Yuvarlak yuzeylerde (silindir) yumusak gecisli isik, duz yuzeylerde (kutu) duz isik.
if yumusak, isik = 'gouraud'; else, isik = 'flat'; end
% Ortam isigi, dagilan isik ve parlaklik degerleri metal / boyali yuzey gorunumu icin
% denenerek secildi. Kenar cizgileri kapali, cunku gercek nesnelerde gorunmez.
s = {'FaceColor', renk, 'EdgeColor', 'none', 'FaceLighting', isik, ...
     'AmbientStrength', 0.45, 'DiffuseStrength', 0.75, ...
     'SpecularStrength', 0.45, 'SpecularExponent', 15, 'BackFaceLighting', 'lit'};
end
