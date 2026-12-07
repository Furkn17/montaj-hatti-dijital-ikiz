function h = mesh_ekstruzyon(ust, P, t1, t2, eksen, renk, yumusak)
%MESH_EKSTRUZYON  2B profili (P: Nx2) bir eksen boyunca t1..t2 arasinda uzatir.
%   eksen = 'x' : profil (y,z) duzleminde      eksen = 'y' : profil (x,z) duzleminde
%   eksen = 'z' : profil (x,y) duzleminde
sD = mesh_stil(renk, false);
if nargin < 7, yumusak = false; end
sE = mesh_stil(renk, yumusak);
N = size(P, 1);
switch eksen
    case 'x', es = @(u, v, t) [t, u, v];
    case 'y', es = @(u, v, t) [u, t, v];
    otherwise, es = @(u, v, t) [u, v, t];
end
V1 = es(P(:,1), P(:,2), t1 * ones(N, 1));
V2 = es(P(:,1), P(:,2), t2 * ones(N, 1));
i1 = (1:N)';  i2 = [2:N 1]';
F = [i1, i2, i2 + N, i1 + N];
h = gobjects(1, 3);
h(1) = patch('Parent', ust, 'Vertices', [V1; V2], 'Faces', F, sE{:});
ws = warning('off', 'all');
tr = triangulation(polyshape(P(:,1), P(:,2)));
warning(ws);
Q = tr.Points;  T = tr.ConnectivityList;  M = size(Q, 1);
h(2) = patch('Parent', ust, 'Vertices', es(Q(:,1), Q(:,2), t1 * ones(M, 1)), 'Faces', T, sD{:});
h(3) = patch('Parent', ust, 'Vertices', es(Q(:,1), Q(:,2), t2 * ones(M, 1)), 'Faces', T, sD{:});
end
