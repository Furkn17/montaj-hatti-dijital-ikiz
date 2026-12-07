function robot_gorsel_guncelle(robot, g, q)
%ROBOT_GORSEL_GUNCELLE  Detayli robot govdesini eklem acilarina (q) gore tasir.
%   L_i = T_i * inv(D_i) = T_(i-1) * Rz(q_i)
for i = 1:6
    Ti = getTransform(robot, q, sprintf('link%d', i));
    set(g.L(i), 'Matrix', Ti * g.Dinv{i});
end
set(g.arac, 'Matrix', getTransform(robot, q, 'arac'));
end
