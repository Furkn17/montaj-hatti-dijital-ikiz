function A = araba_olustur(ax, renk)
%ARABA_OLUSTUR  SUV tipi araba govdesini kizak (skid) ile birlikte cizer.
%   Araba cercevesi: orijin = konveyor ust yuzeyi, x = ileri, z = yukari.
%   Sol on kapi takili DEGILDIR (kapi boslugu gorunur); kapiyi Robot 1 takar.
if nargin < 2, renk = [0.10 0.30 0.55]; end
A.renk = renk;
A.tf = hgtransform('Parent', ax);
koyu  = [0.06 0.06 0.07];
metal = [0.74 0.76 0.79];
cam   = [0.10 0.14 0.20];

% --- Yan profil (x-z) ve 1.76 m genislikte ekstruzyon ---
yay = @(cx, r) [cx + r*cos(linspace(0, pi, 14))', 0.30 + r*sin(linspace(0, pi, 14))'];
prof = [ -2.15 0.30; -2.25 0.45; -2.25 0.70; -2.15 0.85; -2.05 1.10; -1.85 1.42;
         -0.50 1.48;  0.30 1.46;  0.95 1.05;  1.80 0.95;  2.20 0.82;  2.28 0.60; 2.20 0.30;
         yay(1.35, 0.40);
         yay(-1.35, 0.40) ];
mesh_ekstruzyon(A.tf, prof, -0.88, 0.88, 'y', renk, false);

% --- Camlar ---
camS = mesh_stil(cam, false);
arkaYan = [-1.85 1.12; -0.62 1.12; -0.62 1.40; -1.72 1.40];
[kapi, kapiCam] = kapi_profili();
for s = [-1 1]
    patch('Parent', A.tf, 'XData', arkaYan(:,1), 'YData', s*0.886*ones(4,1), 'ZData', arkaYan(:,2), camS{:}, 'SpecularStrength', 0.9);
end
patch('Parent', A.tf, 'XData', kapiCam(:,1), 'YData', 0.886*ones(size(kapiCam,1),1), 'ZData', kapiCam(:,2), camS{:}, 'SpecularStrength', 0.9);
patch('Parent', A.tf, 'XData', [0.36 0.36 0.90 0.90], 'YData', [-0.74 0.74 0.74 -0.74], ...
      'ZData', [1.434 1.434 1.093 1.093], camS{:}, 'SpecularStrength', 0.9);           % on cam
patch('Parent', A.tf, 'XData', [-2.032 -2.032 -1.892 -1.892], 'YData', [-0.70 0.70 0.70 -0.70], ...
      'ZData', [1.148 1.148 1.372 1.372], camS{:}, 'SpecularStrength', 0.9);           % arka cam

% --- Sol kapi boslugu (kapi takilinca ustu kapanir) ve sag kapi derz cizgisi ---
bosS = mesh_stil([0.12 0.12 0.13], false);
A.bosluk = patch('Parent', A.tf, 'XData', kapi(:,1), 'YData', -0.884*ones(size(kapi,1),1), 'ZData', kapi(:,2), bosS{:});
line('Parent', A.tf, 'XData', kapi([1:end 1],1), 'YData', 0.887*ones(size(kapi,1)+1,1), ...
     'ZData', kapi([1:end 1],2), 'Color', [0.03 0.03 0.04], 'LineWidth', 1);
mesh_kutu(A.tf, [0.30 0.89 0.95], [0.16 0.012 0.03], metal);                          % sag kapi kolu

% --- Isiklar, izgara, tavan raylari, aynalar ---
mesh_kutu(A.tf, [2.215 0 0.80], [0.03 1.50 0.035], [0.95 0.97 1.00]);                % on LED bar
mesh_kutu(A.tf, [2.235 -0.62 0.72], [0.03 0.26 0.06], [0.90 0.92 0.95]);
mesh_kutu(A.tf, [2.235  0.62 0.72], [0.03 0.26 0.06], [0.90 0.92 0.95]);
mesh_kutu(A.tf, [-2.19 0 0.80], [0.03 1.50 0.035], [0.90 0.05 0.05]);                % arka LED bar
mesh_kutu(A.tf, [2.255 0 0.50], [0.03 1.00 0.10], koyu);                             % izgara
for s = [-1 1]
    mesh_kutu(A.tf, [-0.75 s*0.60 1.50], [1.70 0.04 0.03], metal);                    % tavan rayi
    mesh_kutu(A.tf, [0.85 s*0.95 1.08], [0.12 0.12 0.08], renk);                      % ayna
end

% --- Tekerlekler (lastik + jant) ---
for xw = [-1.35 1.35]
    for s = [-1 1]
        mesh_silindir(A.tf, [xw s*0.66 0.34], [xw s*0.90 0.34], 0.34, 0.34, koyu, 28);
        mesh_silindir(A.tf, [xw s*0.90 0.34], [xw s*0.905 0.34], 0.22, 0.22, metal, 28);
        mesh_silindir(A.tf, [xw s*0.905 0.34], [xw s*0.915 0.34], 0.05, 0.04, koyu, 16);
    end
end

% --- Alt sasi ve kizak (araba kizakla birlikte konveyorde ilerler) ---
mesh_kutu(A.tf, [0 0 0.26], [3.6 1.3 0.08], koyu);
for s = [-1 1]
    mesh_kutu(A.tf, [0 s*0.50 0.04], [4.0 0.10 0.08], metal);
end
for xk = [-1.8 0 1.8]
    mesh_kutu(A.tf, [xk 0 0.06], [0.10 1.10 0.06], metal);
end
end
