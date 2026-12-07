function s = mesh_stil(renk, yumusak)
%MESH_STIL  Tum 3B parcalar icin ortak malzeme / isik ayarlari.
if nargin < 2, yumusak = true; end
if yumusak, isik = 'gouraud'; else, isik = 'flat'; end
s = {'FaceColor', renk, 'EdgeColor', 'none', 'FaceLighting', isik, ...
     'AmbientStrength', 0.45, 'DiffuseStrength', 0.75, ...
     'SpecularStrength', 0.45, 'SpecularExponent', 15, 'BackFaceLighting', 'lit'};
end
