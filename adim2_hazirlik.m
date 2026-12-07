%% ADIM 2 - HAZIRLIK: Simulink modelinin kullanacagi degiskenler
% Adim 1'de planlanan hareketleri her robot icin bir "robot programina"
% cevirir. Simulink'te robot, Stateflow "basla" dedigi anda bu programi
% oynatir; kontrolcu de programdaki referansi takip etmeye calisir.
%
% Program matrisi sutunlari (her satir 0.05 s):
%   1      : program zamani (s)
%   2-7    : referans eklem acilari q_ref (rad)
%   8-13   : referans hizlar  qd_ref (rad/s)
%   14-19  : referans ivmeler qdd_ref (rad/s^2)
%   20     : yuk (1 = robot kapiyi tasiyor)
%   21     : olay (Robot 2: kaynak no, Robot 3: kamera acik)
%   22     : tutucu acikligi (1 acik, 0 kapali)

if ~isfile('fabrika_adim1_kayit.mat')
    error('Once fabrika_adim1 calistirilmali (fabrika_adim1_kayit.mat bulunamadi).');
end
load('fabrika_adim1_kayit.mat');
if ~exist('sahne', 'var')
    error('fabrika_adim1_kayit.mat eski surum: fabrika_adim1 dosyasini bir kez daha calistir.');
end

dtp = kayit.t(2) - kayit.t(1);
fazKume = {[2 3], 5, 7};                 % her robotun calistigi fazlar
progAd = {'prog1', 'prog2', 'prog3'};
for i = 1:3
    idx = find(ismember(kayit.faz, fazKume{i}));
    idx = idx(1):idx(end);
    q   = kayit.q{i}(idx, :);
    qd  = gradient(q', dtp)';            % sayisal turev (merkezi fark)
    qdd = gradient(qd', dtp)';
    tp  = (0:numel(idx)-1)' * dtp;
    yuk = zeros(numel(idx), 1);  olay = zeros(numel(idx), 1);
    switch i
        case 1, yuk  = double(kayit.kapi(idx) == 1);
        case 2, olay = kayit.kaynak(idx);
        case 3, olay = kayit.kamera(idx);
    end
    tut = kayit.tutucu(idx);
    prog = [tp q qd qdd yuk olay tut];
    % Basta ve sonda robot hazir pozunda, hiz ve ivme sifir
    prog([1 end], 8:19) = 0;
    assignin('base', progAd{i}, prog);
    assignin('base', sprintf('q0_%d', i), q(1,:)');
    fprintf('Robot %d programi: %d adim, %.1f s\n', i, numel(idx), tp(end));
end

% Konveyor ve hat parametreleri
KONV.xGiris  = P.arabaGiris;   % baslangic konumu (m)
KONV.vMaks   = P.bantHizi;     % azami bant hizi (m/s)
KONV.Kp      = 1.2;            % konum kontrol kazanci (1/s)
KONV.tau     = 0.3;            % bant motoru zaman sabiti (s)
HAT.istasyonX = P.istasyonX;
HAT.cikisX    = P.arabaCikis;

% Guvenlik senaryosu (Adim 4): bakim operatoru Robot 2 calisirken hucreye girer.
% Yol: [Robot 2 baslangicindan itibaren zaman (s), x (m), y (m)]
%   arka koridordan gelir -> hucreler arasi koridorda ilerler (uyari alani)
%   -> bakim kapisindan hucreye girer (isik perdesi) -> bekler -> geri doner
if exist('GUVENLIK_SENARYOSU', 'var'), GUV.aktif = double(GUVENLIK_SENARYOSU); else, GUV.aktif = 1; end
GUV.yol = [  6.00  5.10 -4.40 ;
             7.90  5.10 -2.50 ;
             8.75  5.95 -2.50 ;
            12.00  5.95 -2.50 ;
            12.85  5.10 -2.50 ;
            14.75  5.10 -4.40 ];
GUV.robotXY = P.tabanXY(2,:);          % lazer tarayici merkezi: Robot 2 tabani
GUV.hucre   = [5.6 8.5 -3.6 -1.4];     % hucre siniri [xmin xmax ymin ymax]

% Kontrolcu secimi ve tork sinirlari
if ~exist('KONTROLCU', 'var'), KONTROLCU = 1; end   % 1: PID+G   2: hesaplanmis tork
Kpar = kontrol_parametreleri();
TAU_MAX = Kpar.tauMax(:);

% Simulasyon ayarlari
SIM.adim = 0.01;       % sabit adim (s), ode4; dijital kontrolcu 100 Hz
SIM.bitis = 120;       % ust sinir; hat bitince "Stop" blogu durdurur

clear robot_dinamik robot_kontrol   % kalici (persistent) modeller tazelensin
fprintf('Adim 2 hazirlik tamam.\n');
