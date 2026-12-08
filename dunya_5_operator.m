function H = dunya_5_operator(ax)
% ==========================================================================
% DOSYA    : dunya_5_operator.m
% GRUP     : DUNYA  (5/6)
% GOREVI   : Guvenlik senaryosundaki bakim operatorunu (baretli, yelekli) cizer.
% KULLANAN : dunya_6_sahne_oynat
% ==========================================================================
%DUNYA_5_OPERATOR  Bakim operatoru modeli (baretli, reflektorlu yelekli).
%   Model kendi cercevesinde cizilir: ayaklar orijinde, yuz +x yonune bakar.
% NEDEN: Guvenlik senaryosunu gorunur kilmak icin hatta yuruyen bir bakim
% operatoru gerekiyor. Tum parcalar tek bir kabin icinde, boylece operatoru
% yurutmek icin sadece bu kabin konumunu degistiriyoruz.
H = hgtransform('Parent', ax);
% Renkler: is guvenligi kiyafeti (turuncu yelek, sari baret) gercekci gorunsun diye.
ten    = [0.87 0.70 0.56];
tulum  = [0.15 0.22 0.38];
yelek  = [1.00 0.45 0.05];
baret  = [0.98 0.85 0.10];
koyu   = [0.10 0.10 0.10];
% s = -1 ve +1: sol ve sag taraf ayni kodla cizilir (bacak, ayak, kol, el).
for s = [-1 1]
    cizim_2_silindir(H, [0 s*0.10 0.00], [0 s*0.10 0.85], 0.075, 0.07, tulum, 14);   % bacaklar
    cizim_1_kutu(H, [0.04 s*0.10 0.03], [0.24 0.10 0.06], koyu);                     % ayakkabilar
    cizim_2_silindir(H, [0 s*0.25 1.42], [0.05 s*0.27 0.88], 0.05, 0.045, tulum, 12); % kollar
    cizim_2_silindir(H, [0.05 s*0.27 0.88], [0.06 s*0.27 0.82], 0.045, 0.04, ten, 10); % eller
end
% Govde ve uzerindeki reflektor bantlar.
cizim_1_kutu(H, [0 0 1.15], [0.26 0.44 0.60], yelek);                                % govde / yelek
cizim_1_kutu(H, [0.131 0 1.05], [0.005 0.40 0.04], [0.85 0.85 0.85]);              % reflektor bant
cizim_1_kutu(H, [0.131 0 1.25], [0.005 0.40 0.04], [0.85 0.85 0.85]);
cizim_2_silindir(H, [0 0 1.45], [0 0 1.52], 0.05, 0.05, ten, 12);                    % boyun
% Bas: hafif basik bir kure.
[X, Y, Z] = sphere(16);
surface('Parent', H, 'XData', 0.11*X, 'YData', 0.10*Y, 'ZData', 0.12*Z + 1.62, ...
        'FaceColor', ten, 'EdgeColor', 'none', 'FaceLighting', 'gouraud');        % bas
% Baret: kurenin sadece ust yarisi, basin biraz uzerinde.
Zb = max(Z, 0);
surface('Parent', H, 'XData', 0.13*X, 'YData', 0.12*Y, 'ZData', 0.10*Zb + 1.67, ...
        'FaceColor', baret, 'EdgeColor', 'none', 'FaceLighting', 'gouraud');      % baret
cizim_2_silindir(H, [0 0 1.66], [0 0 1.68], 0.15, 0.15, baret, 20);                  % baret siperligi
end
