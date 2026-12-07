function tau = robot_kontrol(q, qd, qref, qdref, qddref, eint, yuk, mod)
%ROBOT_KONTROL  Eklem tork kontrolcusu (Simulink "Kontrolcu" blogu cagirir).
%   mod = 1 : PID + yercekimi kompanzasyonu
%   mod = 2 : hesaplanmis tork (ters dinamik)
persistent R K
if isempty(R)
    [R.bos, R.yuklu] = robot_modelleri();
    K = kontrol_parametreleri();
end
if yuk > 0.5, r = R.yuklu; else, r = R.bos; end
q = q(:)';  qd = qd(:)';
e  = qref(:)' - q;
ed = qdref(:)' - qd;
if mod == 1
    tau = K.Kp .* e + K.Ki .* eint(:)' + K.Kd .* ed + gravityTorque(r, q);
else
    v = qddref(:)' + K.wn^2 * e + 2 * K.zeta * K.wn * ed;
    tau = inverseDynamics(r, q, qd, v);
end
tau = tau(:);
end
