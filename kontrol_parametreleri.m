function K = kontrol_parametreleri()
%KONTROL_PARAMETRELERI  Iki kontrolcunun kazanclari.
%
% 1) PID + yercekimi kompanzasyonu (endustride en yaygin yapi):
%       tau = Kp*e + Ki*int(e) + Kd*de + G(q)
%    Kazanclar eklemin gordugu ataletle olceklenmistir (omuz buyuk, bilek kucuk).
K.Kp = [2500 3500 1800 350 220 60];
K.Ki = [ 400  600  300  40  25  6];
K.Kd = [ 220  300  150  22  14  3];
%
% 2) Hesaplanmis tork (computed torque / ters dinamik kontrol):
%       tau = M(q)*(qdd_ref + Kp*e + Kd*de) + C(q,qd)*qd + G(q)
%    Model dogrusallastirir; her eklem wn dogal frekansli, zeta sonumlu
%    ikinci derece sisteme donusur.
K.wn   = 25;      % rad/s
K.zeta = 1.0;     % kritik sonum
%
% Motor tork sinirlari (Nm)
K.tauMax = [900 1100 550 160 120 60];
end
