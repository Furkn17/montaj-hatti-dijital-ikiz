function qdd = simulink_4_robot_dinamigi(q, qd, tau, yuk)
% ==========================================================================
% DOSYA    : simulink_4_robot_dinamigi.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (4/6)
% GOREVI   : Robotun hareket denklemi: torktan ivmeyi hesaplar (Simulink "Robot Dinamigi" blogu).
% KULLANAN : simulink_2_model_olustur icindeki MATLAB Function blogu
% ==========================================================================
%SIMULINK_4_ROBOT_DINAMIGI  Robotun hareket denklemi (Simulink "Robot Dinamigi" blogu cagirir).
%   M(q) qdd + C(q,qd) qd + G(q) = tau - B qd
%   qdd = forwardDynamics(...)  ->  Articulated Body Algorithm (Featherstone)
%   yuk = 1 ise robot kapiyi tasiyordur (ucta +15 kg).
% NEDEN: Bu fonksiyon Simulink tarafindan her 10 ms'de cagrilir. Robot modelini
% her seferinde yeniden kurmak cok yavas olurdu; persistent ile bir kez kurup sakliyoruz.
persistent R B
if isempty(R)
    [R.bos, R.yuklu] = robot_2_yuklu_modeller();
    % Eklem surtunmesi: gercek robottaki disli ve yatak kayiplarini temsil eder.
    % Kontrolcuye bilerek verilmedi; kontrolcunun bilmedigi bir model hatasi olsun diye.
    B = [8 8 5 2 1 0.5];          % eklem viskoz surtunme katsayilari (Nm.s/rad)
end
% Robot kapiyi tutuyorsa 15 kg'li model, tutmuyorsa bos model kullanilir.
if yuk > 0.5, r = R.yuklu; else, r = R.bos; end
% Toolbox fonksiyonlari satir vektor istedigi icin bicimi ceviriyoruz.
qr = q(:)';  qdr = qd(:)';
% Surtunme motor torkunun bir kismini yer; robota kalan net tork.
tauNet = tau(:)' - B .* qdr;      % surtunme kontrolcunun bilmedigi bir etki
% Ileri dinamik: bu torkla robotun eklemleri ne kadar hizlanir? Simulink sonra
% bu ivmeyi iki kez integre edip hiz ve aciyi bulur.
qdd = forwardDynamics(r, qr, qdr, tauNet)';
end
