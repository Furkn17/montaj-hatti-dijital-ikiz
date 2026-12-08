function tau = simulink_5_kontrolcu(q, qd, qref, qdref, qddref, eint, yuk, mod)
% ==========================================================================
% DOSYA    : simulink_5_kontrolcu.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (5/6)
% GOREVI   : Iki kontrolcu: PID + yercekimi ve hesaplanmis tork (Simulink "Kontrolcu" blogu).
% KULLANAN : simulink_2_model_olustur icindeki MATLAB Function blogu
% ==========================================================================
%SIMULINK_5_KONTROLCU  Eklem tork kontrolcusu (Simulink "Kontrolcu" blogu cagirir).
%   mod = 1 : PID + yercekimi kompanzasyonu
%   mod = 2 : hesaplanmis tork (ters dinamik)
% NEDEN: Simulink her 10 ms'de cagirdigi icin robot modelleri ve kazanclar
% yalnizca ilk cagrida yuklenip saklaniyor.
persistent R K
if isempty(R)
    [R.bos, R.yuklu] = robot_2_yuklu_modeller();
    K = simulink_6_kontrol_parametreleri();
end
% Hesaplanmis tork kontrolcusu kapinin agirligini bilmeli; dogru modeli seciyoruz.
if yuk > 0.5, r = R.yuklu; else, r = R.bos; end
q = q(:)';  qd = qd(:)';
% e: aci hatasi (istenen - gercek), ed: hiz hatasi.
e  = qref(:)' - q;
ed = qdref(:)' - qd;
% mod 1 - PID + yercekimi: hataya, hatanin birikimine ve degisim hizina gore
% tork uretir; robotun kendi agirligini tasimak icin G(q) basta eklenir.
if mod == 1
    tau = K.Kp .* e + K.Ki .* eint(:)' + K.Kd .* ed + gravityTorque(r, q);
else
    % mod 2 - Hesaplanmis tork: once istenen ivmeyi hata duzeltmesiyle bulur (v),
    % sonra robot modeliyle bu ivme icin gereken torku tam olarak hesaplar.
    % Kp = wn^2 ve Kd = 2*zeta*wn secimi her eklemi kritik sonumlu yapar.
    v = qddref(:)' + K.wn^2 * e + 2 * K.zeta * K.wn * ed;
    tau = inverseDynamics(r, q, qd, v);
end
% Simulink sutun vektor bekledigi icin bicimi geri ceviriyoruz.
tau = tau(:);
end
