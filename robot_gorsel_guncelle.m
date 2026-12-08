function robot_gorsel_guncelle(robot, g, q)
%ROBOT_GORSEL_GUNCELLE  Detayli robot govdesini eklem acilarina (q) gore tasir.
%   L_i = T_i * inv(D_i) = T_(i-1) * Rz(q_i)
% NEDEN: Robotu her karede bastan cizmek yavas olurdu. Bunun yerine her uzvun
% kabinin (hgtransform) matrisini degistiriyoruz; parcalar kendiliginden tasinir.
% Matris ileri kinematikten gelir, bu yuzden ekrandaki hareket hesapla birebir aynidir.
for i = 1:6
    % i. eklem cercevesinin dunyaya gore konumu ve yonu (ileri kinematik).
    Ti = getTransform(robot, q, sprintf('link%d', i));
    % Dinv ile DH cercevesinden uzvun cizildigi cerceveye geciyoruz.
    set(g.L(i), 'Matrix', Ti * g.Dinv{i});
end
% Uctaki arac (tutucu / kaynak tabancasi / kamera) da robotun ucuna tasinir.
set(g.arac, 'Matrix', getTransform(robot, q, 'arac'));
end
