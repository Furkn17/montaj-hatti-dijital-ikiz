function K = simulink_6_kontrol_parametreleri()
% ==========================================================================
% DOSYA    : simulink_6_kontrol_parametreleri.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (6/6)
% GOREVI   : Kontrolcu kazanclari ve motor tork sinirlari.
% KULLANAN : simulink_5_kontrolcu, simulink_1_hazirlik
% ==========================================================================
%SIMULINK_6_KONTROL_PARAMETRELERI  Iki kontrolcunun kazanclari.
%
% 1) PID + yercekimi kompanzasyonu (endustride en yaygin yapi):
%       tau = Kp*e + Ki*int(e) + Kd*de + G(q)
%    Kazanclar eklemin gordugu ataletle olceklenmistir (omuz buyuk, bilek kucuk).
% NEDEN: Kazanclari tek dosyada tutuyoruz ki iki kontrolcu de ayni yerden okusun
% ve ayar yapmak kolay olsun. Omuz (2. eklem) en agir yuku tasidigi icin en buyuk
% kazanca, bilek ucu (6. eklem) en kucuk kazanca sahip.
K.Kp = [2500 3500 1800 350 220 60];
% Ki: kalici hatayi zamanla siler. Cok buyuk olursa salinim yapar, bu yuzden Kp'den kucuk.
K.Ki = [ 400  600  300  40  25  6];
% Kd: hatanin degisim hizina karsi fren; asimi ve salinimi azaltir.
K.Kd = [ 220  300  150  22  14  3];
%
% 2) Hesaplanmis tork (computed torque / ters dinamik kontrol):
%       tau = M(q)*(qdd_ref + Kp*e + Kd*de) + C(q,qd)*qd + G(q)
%    Model dogrusallastirir; her eklem wn dogal frekansli, zeta sonumlu
%    ikinci derece sisteme donusur.
% wn = 25 rad/s: 100 Hz ornekleme icin yeterince yavas, takip icin yeterince hizli.
K.wn   = 25;      % rad/s
% zeta = 1: asim yapmadan en hizli oturma (kritik sonum).
K.zeta = 1.0;     % kritik sonum
%
% Motor tork sinirlari (Nm)
% Gercek motorlarin sinirsiz tork veremeyecegini modellemek icin. Simulink'teki
% 'Tork Siniri' blogu bu degerleri kullanir.
K.tauMax = [900 1100 550 160 120 60];
end
