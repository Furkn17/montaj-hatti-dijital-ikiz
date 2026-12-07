function P = mesh_kapsul(c1, r1, c2, r2, n)
%MESH_KAPSUL  Iki daireyi saran (konveks zarf) 2B profil: robot kolu yan profili.
if nargin < 5, n = 40; end
t = linspace(0, 2*pi, n+1)';  t(end) = [];
X = [c1(1) + r1*cos(t), c1(2) + r1*sin(t); c2(1) + r2*cos(t), c2(2) + r2*sin(t)];
k = convhull(X(:,1), X(:,2));  k(end) = [];
P = X(k, :);
end
