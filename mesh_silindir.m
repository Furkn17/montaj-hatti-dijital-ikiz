function h = mesh_silindir(ust, p1, p2, r1, r2, renk, n)
%MESH_SILINDIR  p1'den p2'ye uzanan, kapakli (istenirse konik) silindir cizer.
%   r1: p1 tarafindaki yaricap, r2: p2 tarafindaki yaricap.
sY = mesh_stil(renk, true);  sD = mesh_stil(renk, false);
if nargin < 7, n = 32; end
p1 = p1(:)';  p2 = p2(:)';
v = p2 - p1;  L = norm(v);  z = v / L;
if abs(z(1)) < 0.9, t = [1 0 0]; else, t = [0 1 0]; end
x = cross(t, z);  x = x / norm(x);  y = cross(z, x);
th = linspace(0, 2*pi, n+1)';
A = p1 + r1 * (cos(th) * x + sin(th) * y);
B = p2 + r2 * (cos(th) * x + sin(th) * y);
h = gobjects(1, 3);
h(1) = surface('Parent', ust, 'XData', [A(:,1)'; B(:,1)'], 'YData', [A(:,2)'; B(:,2)'], ...
               'ZData', [A(:,3)'; B(:,3)'], sY{:});
h(2) = patch('Parent', ust, 'XData', A(1:n,1), 'YData', A(1:n,2), 'ZData', A(1:n,3), sD{:});
h(3) = patch('Parent', ust, 'XData', B(1:n,1), 'YData', B(1:n,2), 'ZData', B(1:n,3), sD{:});
end
