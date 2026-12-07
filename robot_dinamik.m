function qdd = robot_dinamik(q, qd, tau, yuk)
%ROBOT_DINAMIK  Robotun hareket denklemi (Simulink "Robot Dinamigi" blogu cagirir).
%   M(q) qdd + C(q,qd) qd + G(q) = tau - B qd
%   qdd = forwardDynamics(...)  ->  Articulated Body Algorithm (Featherstone)
%   yuk = 1 ise robot kapiyi tasiyordur (ucta +15 kg).
persistent R B
if isempty(R)
    [R.bos, R.yuklu] = robot_modelleri();
    B = [8 8 5 2 1 0.5];          % eklem viskoz surtunme katsayilari (Nm.s/rad)
end
if yuk > 0.5, r = R.yuklu; else, r = R.bos; end
qr = q(:)';  qdr = qd(:)';
tauNet = tau(:)' - B .* qdr;      % surtunme kontrolcunun bilmedigi bir etki
qdd = forwardDynamics(r, qr, qdr, tauNet)';
end
