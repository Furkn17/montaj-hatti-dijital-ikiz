function K = kapi_olustur(ax, renk)
%KAPI_OLUSTUR  Kapiyi kendi cercevesinde cizer (orijin = ust kenarin ortasi).
[kapi, cam, ustZ] = kapi_profili();
K = hgtransform('Parent', ax);
mesh_ekstruzyon(K, [kapi(:,1) kapi(:,2) - ustZ], -0.015, 0.015, 'y', renk, false);
camS = mesh_stil([0.10 0.14 0.20], false);
for yy = [-0.0165 0.0165]
    patch('Parent', K, 'XData', cam(:,1), 'YData', yy * ones(size(cam,1), 1), ...
          'ZData', cam(:,2) - ustZ, camS{:}, 'SpecularStrength', 0.9);
end
mesh_kutu(K, [0.30 -0.021 0.95 - ustZ], [0.16 0.012 0.03], [0.75 0.77 0.80]);   % kapi kolu
end
