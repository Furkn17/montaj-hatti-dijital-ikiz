function [kapi, cam, ustZ] = dunya_4_kapi_profili()
% ==========================================================================
% DOSYA    : dunya_4_kapi_profili.m
% GRUP     : DUNYA  (4/6)
% GOREVI   : Kapinin seklini (yan profil koordinatlari) tek bir yerde tanimlar.
% KULLANAN : dunya_2_araba, dunya_3_kapi, kinematik_1_hat_plani
% ==========================================================================
%DUNYA_4_KAPI_PROFILI  Sol on kapinin yan profili (araba cercevesinde x-z, metre).
%   kapi : kapi dis hatti     cam : kapi cami     ustZ : tutma noktasinin yuksekligi
% NEDEN: Kapinin seklini tek bir yerde tanimliyoruz. Hem arabadaki kapi boslugu
% hem robotun tasidigi kapi ayni profilden cizilsin, birebir otursun diye.
% Koseler araba cercevesinde (x ileri, z yukari) metre cinsinden.
kapi = [-0.55 0.38; 0.55 0.38; 0.58 0.95; 0.45 1.30; -0.55 1.40];
% Kapi cami: kapinin icinde kalan dortgen.
cam  = [-0.48 1.02; 0.50 1.02; 0.41 1.27; -0.48 1.33];
% Robot kapiyi ust kenarindan tutar; bu yukseklik tutma noktasini verir.
ustZ = 1.345;    % kapinin ust kenari, x = 0 noktasinda
end
