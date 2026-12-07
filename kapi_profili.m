function [kapi, cam, ustZ] = kapi_profili()
%KAPI_PROFILI  Sol on kapinin yan profili (araba cercevesinde x-z, metre).
%   kapi : kapi dis hatti     cam : kapi cami     ustZ : tutma noktasinin yuksekligi
kapi = [-0.55 0.38; 0.55 0.38; 0.58 0.95; 0.45 1.30; -0.55 1.40];
cam  = [-0.48 1.02; 0.50 1.02; 0.41 1.27; -0.48 1.33];
ustZ = 1.345;    % kapinin ust kenari, x = 0 noktasinda
end
