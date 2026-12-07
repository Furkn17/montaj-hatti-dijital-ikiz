function h = mesh_kutu(ust, merkez, boyut, renk, kenar)
%MESH_KUTU  Merkezi ve boyutlari verilen dikdortgen prizma cizer.
sY = mesh_stil(renk, true);  sD = mesh_stil(renk, false);
if nargin < 5, kenar = 'none'; end
b = boyut(:)' / 2;
V = [-1 -1 -1; 1 -1 -1; 1 1 -1; -1 1 -1; -1 -1 1; 1 -1 1; 1 1 1; -1 1 1] .* b + merkez(:)';
F = [1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8];
h = patch('Parent', ust, 'Vertices', V, 'Faces', F, sD{:}, 'EdgeColor', kenar);
end
