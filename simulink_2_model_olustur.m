function mdl = simulink_2_model_olustur()
% ==========================================================================
% DOSYA    : simulink_2_model_olustur.m
% GRUP     : SIMULINK (ADIM 2 ve 4)  (2/6)
% GOREVI   : fabrika_adim2.slx Simulink modelini koddan blok blok kurar: 3 robot alt sistemi,
%            konveyor, Stateflow hat yoneticisi, guvenlik zinciri ve kayit bloklari.
% KULLANAN : simulink_3_calistir, PROJE_CALISTIR (SECIM 6)
% ==========================================================================
%SIMULINK_2_MODEL_OLUSTUR  "fabrika_adim2.slx" Simulink modelini sifirdan kurar.
%
%   Ust seviye:
%     [Hat Yoneticisi (Stateflow)] --hedefX--> [Konveyor] --x, v--> geri
%                 |  r1/r2/r3 (basla)                  ^
%                 v                                    |
%     [Robot 1] [Robot 2] [Robot 3] --bitti--> (Memory) --> Hat Yoneticisi
%     Kayit bloklari (To Workspace) + Stop Simulation
%
%   Her "Robot i" alt sistemi:
%     Yorunge Uretici -> Kontrolcu -> Tork Siniri -> Robot Dinamigi -> 1/s -> 1/s
%           ^               ^  ^                                        |     |
%           |               |  +------------------- qd -----------------+     |
%           |               +---------------------- q ------------------------+
%           +-- basla (Stateflow)
%
%   Gerekli degiskenler: simulink_1_hazirlik.m olusturur.

% NEDEN: Modeli fareyle cizmek yerine koddan kuruyoruz. Boylece model her zaman
% kodla birebir ayni olur, tekrar uretilebilir ve hangi blogun neden orada
% oldugu kodda yazili kalir. Once eski model kapatilip silinir.
mdl = 'fabrika_adim2';
if bdIsLoaded(mdl), close_system(mdl, 0); end
if isfile([mdl '.slx']), delete([mdl '.slx']); end
new_system(mdl);
% Simulink ve Stateflow blok kutuphanelerini yukle (add_block bunlardan kopyalar).
load_system('simulink');
load_system('sflib');

% NEDEN: Sabit adimli ode4 (Runge-Kutta 4). Dijital kontrolcu 10 ms'de bir calistigi
% icin sabit adim gerekli; ode4 bu adimda hem kararli hem yeterince dogru.
% Adim ve bitis suresi simulink_1_hazirlik'taki SIM yapisindan okunur.
set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'ode4', 'FixedStep', 'SIM.adim', ...
          'StopTime', 'SIM.bitis', 'SaveTime', 'off', 'SaveOutput', 'off', ...
          'ReturnWorkspaceOutputs', 'on');

%% ---------------- Robot alt sistemleri ----------------
for i = 1:3
    % Uc robot ayni yapida; ayni fonksiyonla uc alt sistem kuruluyor.
    robotAltSistem(mdl, i, [430 60 + (i-1)*230 650 230 + (i-1)*230]);
end

%% ---------------- Konveyor alt sistemi ----------------
% Arabayi tasiyan bant: konum kontrollu bir motor modeli.
konveyorAltSistem(mdl, [430 760 650 860]);

%% ---------------- Stateflow hat yoneticisi ----------------
% Hattin beyni: Stateflow durum makinesi.
hatYoneticisi(mdl, [80 280 300 560]);

%% ---------------- Baglantilar ----------------
% Stateflow cikislari: 1 hedefX, 2 r1, 3 r2, 4 r3, 5 faz, 6 son
% BAGLANTILAR: Hat yoneticisi konveyore hedef konumu, robotlara 'basla'
% sinyalini gonderir; konveyor de arabanin konumunu ve hizini geri bildirir.
add_line(mdl, 'Hat Yoneticisi/1', 'Konveyor/1', 'autorouting', 'smart');
for i = 1:3
    add_line(mdl, sprintf('Hat Yoneticisi/%d', i + 1), sprintf('Robot %d/1', i), 'autorouting', 'smart');
end
% Konveyor cikislari: 1 x, 2 v  ->  Stateflow girisleri 1 x, 2 v
add_line(mdl, 'Konveyor/1', 'Hat Yoneticisi/1', 'autorouting', 'smart');
add_line(mdl, 'Konveyor/2', 'Hat Yoneticisi/2', 'autorouting', 'smart');
% Robot "bitti" (cikis 8) -> Memory -> Stateflow girisleri 3..5
for i = 1:3
    % NEDEN Memory blogu: Robotun 'bitti' sinyali ayni adimda Stateflow'a donerse
    % Simulink cebirsel dongu hatasi verir. Bir adimlik (10 ms) gecikme donguyu kirar.
    mb = sprintf('Bitti Gecikme %d', i);
    add_block('simulink/Discrete/Memory', [mdl '/' mb], ...
              'Position', [700 190 + (i-1)*230 730 210 + (i-1)*230]);
    add_line(mdl, sprintf('Robot %d/8', i), [mb '/1'], 'autorouting', 'smart');
    add_line(mdl, [mb '/1'], sprintf('Hat Yoneticisi/%d', i + 2), 'autorouting', 'smart');
end
% Stop
% Hat isini bitirince simulasyon kendiliginden dursun (120 s'yi beklemesin).
add_block('simulink/Sinks/Stop Simulation', [mdl '/Hat Bitti'], 'Position', [350 560 380 590]);
add_line(mdl, 'Hat Yoneticisi/6', 'Hat Bitti/1', 'autorouting', 'smart');

%% ---------------- Guvenlik (Adim 4) ----------------
% Operator -> Guvenlik Sensorleri (lazer tarayici + isik perdesi)
%          -> Guvenlik Denetleyicisi (Stateflow) -> Hiz Sinirlayici -> Robot 2 "hiz"
% GUVENLIK ZINCIRI (Adim 4): Operator -> Sensorler -> Guvenlik Denetleyicisi ->
% Hiz Sinirlayici -> Robot 2. Operator, Robot 2 calismaya baslayinca yurumeye
% baslar; bu yuzden Hat Yoneticisi'nin r2 cikisi operatore de baglanir.
add_block('simulink/Sources/Clock', [mdl '/Saat'], 'Position', [760 20 790 40]);
add_block('simulink/Sources/Constant', [mdl '/Operator Yolu'], 'Value', 'GUV.yol', 'Position', [60 640 140 660]);
add_block('simulink/Sources/Constant', [mdl '/Senaryo Aktif'], 'Value', 'GUV.aktif', 'Position', [60 680 140 700]);
mfBlok([mdl '/Operator'], [190 600 300 710], operatorKodu());
add_line(mdl, 'Hat Yoneticisi/3', 'Operator/1', 'autorouting', 'smart');
add_line(mdl, 'Saat/1', 'Operator/2', 'autorouting', 'smart');
add_line(mdl, 'Operator Yolu/1', 'Operator/3', 'autorouting', 'smart');
add_line(mdl, 'Senaryo Aktif/1', 'Operator/4', 'autorouting', 'smart');
% Sensorler: lazer tarayici Robot 2 tabanina mesafeyi olcer, isik perdesi
% operatorun hucre sinirini gecip gecmedigine bakar.
add_block('simulink/Sources/Constant', [mdl '/Robot 2 Konumu'], 'Value', 'GUV.robotXY', 'Position', [190 730 270 750]);
add_block('simulink/Sources/Constant', [mdl '/Hucre Siniri'], 'Value', 'GUV.hucre', 'Position', [190 770 270 790]);
mfBlok([mdl '/Guvenlik Sensorleri'], [330 620 430 790], sensorKodu());
add_line(mdl, 'Operator/1', 'Guvenlik Sensorleri/1', 'autorouting', 'smart');
add_line(mdl, 'Operator/2', 'Guvenlik Sensorleri/2', 'autorouting', 'smart');
add_line(mdl, 'Operator/3', 'Guvenlik Sensorleri/3', 'autorouting', 'smart');
add_line(mdl, 'Robot 2 Konumu/1', 'Guvenlik Sensorleri/4', 'autorouting', 'smart');
add_line(mdl, 'Hucre Siniri/1', 'Guvenlik Sensorleri/5', 'autorouting', 'smart');
% Stateflow guvenlik denetleyicisi: mesafe ve perdeye gore hiz carpani uretir.
guvenlikDenetleyicisi(mdl, [80 830 300 960]);
add_line(mdl, 'Guvenlik Sensorleri/1', 'Guvenlik Denetleyicisi/1', 'autorouting', 'smart');
add_line(mdl, 'Guvenlik Sensorleri/2', 'Guvenlik Denetleyicisi/2', 'autorouting', 'smart');
% NEDEN Rate Limiter: hiz carpani bir anda 1'den 0'a inerse robotta tork sicramasi
% ve sarsinti olur. Hiz en fazla 3/s duser, 1/s artar; yavas moddan 0.08 s'de durur.
add_block('simulink/Discontinuities/Rate Limiter', [mdl '/Hiz Sinirlayici'], 'RisingSlewLimit', '1', ...
          'FallingSlewLimit', '-3', 'Position', [340 860 380 890]);
add_line(mdl, 'Guvenlik Denetleyicisi/1', 'Hiz Sinirlayici/1', 'autorouting', 'smart');
add_line(mdl, 'Hiz Sinirlayici/1', 'Robot 2/2', 'autorouting', 'smart');
% Guvenlik senaryosu sadece Robot 2 hucresinde; Robot 1 ve 3 hep tam hizda.
add_block('simulink/Sources/Constant', [mdl '/Tam Hiz'], 'Value', '1', 'Position', [340 20 370 40]);
add_line(mdl, 'Tam Hiz/1', 'Robot 1/2', 'autorouting', 'smart');
add_line(mdl, 'Tam Hiz/1', 'Robot 3/2', 'autorouting', 'smart');

%% ---------------- Kayit (To Workspace, 0.05 s) ----------------
% KAYIT: Sonuclari analiz icin MATLAB'e aktaran To Workspace bloklari
% (0.05 s aralikla). log_durum: zaman, eklem acilari, araba konumu, faz, olaylar;
% log_qd: hizlar; log_tau: torklar; log_ref: referans acilar; log_guv: guvenlik.
kayitBlogu(mdl, 'log_durum', [1000 40 1005 340], ...
    {'Saat/1', 'Robot 1/1', 'Robot 2/1', 'Robot 3/1', 'Konveyor/1', 'Hat Yoneticisi/5', ...
     'Robot 1/5', 'Robot 2/6', 'Robot 3/6', 'Robot 1/7'});
kayitBlogu(mdl, 'log_qd',  [1000 380 1005 470], {'Robot 1/2', 'Robot 2/2', 'Robot 3/2'});
kayitBlogu(mdl, 'log_tau', [1000 500 1005 590], {'Robot 1/3', 'Robot 2/3', 'Robot 3/3'});
kayitBlogu(mdl, 'log_ref', [1000 620 1005 710], {'Robot 1/4', 'Robot 2/4', 'Robot 3/4'});
kayitBlogu(mdl, 'log_guv', [1000 760 1005 880], {'Operator/1', 'Operator/2', 'Operator/3', ...
    'Hiz Sinirlayici/1', 'Guvenlik Denetleyicisi/2', 'Guvenlik Sensorleri/1'});

% Bloklari otomatik yerlestir, renklendir, aciklama notlarini ekle ve kaydet.
modelDuzenle(mdl);
save_system(mdl, fullfile(pwd, [mdl '.slx']));
fprintf('Model olusturuldu: %s.slx\n', mdl);
end

%% =====================================================================
function robotAltSistem(mdl, i, konum)
% ROBOT ALT SISTEMI. Bos bir alt sistem ekle ve icindeki varsayilan giris/cikis
% bloklarini sil; kendi portlarimizi isimleriyle ekleyecegiz.
sub = sprintf('%s/Robot %d', mdl, i);
add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', konum);
delete_line(sub, 'In1/1', 'Out1/1');
delete_block([sub '/In1']);  delete_block([sub '/Out1']);

% Girisler: basla (Hat Yoneticisi'nden) ve hiz (guvenlikten gelen hiz carpani).
% Cikislar: aci, hiz, tork, referans, yuk, olay, tutucu, bitti.
add_block('simulink/Sources/In1', [sub '/basla'], 'Position', [20 100 50 114]);
add_block('simulink/Sources/In1', [sub '/hiz'], 'Position', [20 290 50 304]);   % guvenlik hiz carpani
cikislar = {'q', 'qd', 'tau', 'q_ref', 'yuk', 'olay', 'tutucu', 'bitti'};
for k = 1:numel(cikislar)
    add_block('simulink/Sinks/Out1', [sub '/' cikislar{k}], 'Position', [1180 30 + 45*k 1210 44 + 45*k]);
end
% Saat ve robot programi (simulink_1_hazirlik'in urettigi prog1/2/3 tablosu).
add_block('simulink/Sources/Clock', [sub '/Saat'], 'Position', [20 160 50 180]);
add_block('simulink/Sources/Constant', [sub '/Robot Programi'], 'Value', sprintf('prog%d', i), ...
          'Position', [20 220 90 250]);
add_block('simulink/Sources/Constant', [sub '/Kontrolcu Secimi'], 'Value', 'KONTROLCU', ...
          'Position', [330 330 380 360]);

% Yorunge uretici
% Yorunge uretici: 'basla' geldigi andan itibaren programi okur ve o an olmasi
% gereken aci, hiz ve ivmeyi verir. Guvenlik hizi kadar yavas ilerler.
mfBlok([sub '/Yorunge Uretici'], [150 80 290 260], yoruungeKodu());
add_line(sub, 'basla/1', 'Yorunge Uretici/1');
add_line(sub, 'Saat/1', 'Yorunge Uretici/2');
add_line(sub, 'Robot Programi/1', 'Yorunge Uretici/3');
add_line(sub, 'hiz/1', 'Yorunge Uretici/4', 'autorouting', 'smart');

% Hata integrali (PID'nin I terimi)
% PID'nin I terimi icin hatanin zaman icindeki toplami.
add_block('simulink/Math Operations/Sum', [sub '/Hata'], 'Inputs', '+-', 'Position', [420 30 440 50]);
add_block('simulink/Continuous/Integrator', [sub '/Hata Integrali'], 'Position', [470 25 500 55]);

% Kontrolcu
% Kontrolcu: torku hesaplar (simulink_5_kontrolcu.m). Tork Siniri motorun verebilecegi
% en buyuk torku asmasini engeller.
mfBlok([sub '/Kontrolcu'], [560 70 700 330], kontrolKodu());
add_block('simulink/Discontinuities/Saturation', [sub '/Tork Siniri'], ...
          'UpperLimit', 'TAU_MAX', 'LowerLimit', '-TAU_MAX', 'Position', [740 185 780 215]);
% Robot dinamigi + iki integrator
% NEDEN iki integrator: Dinamik blogu torktan IVMEYI bulur. Ivme bir kez integre
% edilince hiz, bir kez daha integre edilince aci olur. Aci ve hiz geri donup
% kontrolcuye girer; kapali dongu boyle kurulur. Baslangic acisi q0_i.
mfBlok([sub '/Robot Dinamigi'], [820 150 950 280], dinamikKodu());
add_block('simulink/Continuous/Integrator', [sub '/Hiz Integrali'], 'InitialCondition', 'zeros(6,1)', ...
          'Position', [990 195 1020 225]);
add_block('simulink/Continuous/Integrator', [sub '/Konum Integrali'], 'InitialCondition', sprintf('q0_%d', i), ...
          'Position', [1060 195 1090 225]);

% Kontrolcu girisleri: q, qd, qref, qdref, qddref, eint, yuk, mod
% Kontrolcunun 8 girisi: gercek aci, gercek hiz, referans aci/hiz/ivme,
% hata integrali, kapi yuku ve kontrolcu secimi.
add_line(sub, 'Konum Integrali/1', 'Kontrolcu/1', 'autorouting', 'smart');
add_line(sub, 'Hiz Integrali/1', 'Kontrolcu/2', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/1', 'Kontrolcu/3', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/2', 'Kontrolcu/4', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/3', 'Kontrolcu/5', 'autorouting', 'smart');
add_line(sub, 'Hata Integrali/1', 'Kontrolcu/6', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/4', 'Kontrolcu/7', 'autorouting', 'smart');
add_line(sub, 'Kontrolcu Secimi/1', 'Kontrolcu/8', 'autorouting', 'smart');
% Hata = q_ref - q
% Hata = istenen aci - gercek aci, sonra integrale.
add_line(sub, 'Yorunge Uretici/1', 'Hata/1', 'autorouting', 'smart');
add_line(sub, 'Konum Integrali/1', 'Hata/2', 'autorouting', 'smart');
add_line(sub, 'Hata/1', 'Hata Integrali/1');
% Tork -> dinamik
% Tork -> sinir -> dinamik -> ivme -> hiz -> aci zinciri.
add_line(sub, 'Kontrolcu/1', 'Tork Siniri/1');
add_line(sub, 'Konum Integrali/1', 'Robot Dinamigi/1', 'autorouting', 'smart');
add_line(sub, 'Hiz Integrali/1', 'Robot Dinamigi/2', 'autorouting', 'smart');
add_line(sub, 'Tork Siniri/1', 'Robot Dinamigi/3');
add_line(sub, 'Yorunge Uretici/4', 'Robot Dinamigi/4', 'autorouting', 'smart');
add_line(sub, 'Robot Dinamigi/1', 'Hiz Integrali/1');
add_line(sub, 'Hiz Integrali/1', 'Konum Integrali/1');
% Cikislar
% Sonuclari alt sistemin cikislarina bagla (kayit ve Stateflow icin).
add_line(sub, 'Konum Integrali/1', 'q/1', 'autorouting', 'smart');
add_line(sub, 'Hiz Integrali/1', 'qd/1', 'autorouting', 'smart');
add_line(sub, 'Tork Siniri/1', 'tau/1', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/1', 'q_ref/1', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/4', 'yuk/1', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/5', 'olay/1', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/6', 'tutucu/1', 'autorouting', 'smart');
add_line(sub, 'Yorunge Uretici/7', 'bitti/1', 'autorouting', 'smart');
end

function konveyorAltSistem(mdl, konum)
% KONVEYOR: Arabayi zamana gore isinlamak yerine gercek bir motor gibi modelliyoruz.
% Zincir: konum hatasi -> Kp (hiz istegi) -> hiz siniri (1.5 m/s) -> motor
% (0.3 s zaman sabiti) -> hiz -> konum. Araba hedefe yaklastikca yumusakca yavaslar.
sub = [mdl '/Konveyor'];
add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', konum);
delete_line(sub, 'In1/1', 'Out1/1');
delete_block([sub '/In1']);  delete_block([sub '/Out1']);
add_block('simulink/Sources/In1',  [sub '/hedefX'], 'Position', [20 50 50 64]);
add_block('simulink/Sinks/Out1',   [sub '/x'],      'Position', [720 50 750 64]);
add_block('simulink/Sinks/Out1',   [sub '/v'],      'Position', [720 130 750 144]);
add_block('simulink/Math Operations/Sum', [sub '/Konum Hatasi'], 'Inputs', '+-', 'Position', [90 45 110 65]);
add_block('simulink/Math Operations/Gain', [sub '/Kp'], 'Gain', 'KONV.Kp', 'Position', [140 40 180 70]);
add_block('simulink/Discontinuities/Saturation', [sub '/Hiz Siniri'], 'UpperLimit', 'KONV.vMaks', ...
          'LowerLimit', '-KONV.vMaks', 'Position', [210 40 250 70]);
add_block('simulink/Math Operations/Sum', [sub '/Hiz Hatasi'], 'Inputs', '+-', 'Position', [290 45 310 65]);
add_block('simulink/Math Operations/Gain', [sub '/Motor'], 'Gain', '1/KONV.tau', 'Position', [340 40 380 70]);
add_block('simulink/Continuous/Integrator', [sub '/Hiz'], 'InitialCondition', '0', 'Position', [420 40 450 70]);
add_block('simulink/Continuous/Integrator', [sub '/Konum'], 'InitialCondition', 'KONV.xGiris', ...
          'Position', [540 40 570 70]);
% Iki geri besleme: konum ve hiz. Cikislar: x ve v.
add_line(sub, 'hedefX/1', 'Konum Hatasi/1');
add_line(sub, 'Konum Hatasi/1', 'Kp/1');
add_line(sub, 'Kp/1', 'Hiz Siniri/1');
add_line(sub, 'Hiz Siniri/1', 'Hiz Hatasi/1');
add_line(sub, 'Hiz Hatasi/1', 'Motor/1');
add_line(sub, 'Motor/1', 'Hiz/1');
add_line(sub, 'Hiz/1', 'Konum/1');
add_line(sub, 'Konum/1', 'x/1');
add_line(sub, 'Hiz/1', 'v/1', 'autorouting', 'smart');
add_line(sub, 'Konum/1', 'Konum Hatasi/2', 'autorouting', 'smart');
add_line(sub, 'Hiz/1', 'Hiz Hatasi/2', 'autorouting', 'smart');
end

function hatYoneticisi(mdl, konum)
% HAT YONETICISI: Stateflow semasini da koddan ciziyoruz. Ayrik zamanli
% (10 ms), MATLAB eylem dilli bir sema.
blk = [mdl '/Hat Yoneticisi'];
add_block('sflib/Chart', blk, 'Position', konum);
rt = sfroot;
ch = rt.find('-isa', 'Stateflow.Chart', 'Path', blk);
ch.ActionLanguage = 'MATLAB';
ch.ChartUpdate = 'DISCRETE';
ch.SampleTime = '0.01';

% Girisler: arabanin konumu ve hizi, robotlarin 'bitti' sinyalleri.
% Cikislar: konveyorun hedefi, robotlara basla, faz ve hat bitti.
girisler = {'x', 'v', 'r1Bitti', 'r2Bitti', 'r3Bitti'};
for k = 1:numel(girisler)
    d = Stateflow.Data(ch);  d.Name = girisler{k};  d.Scope = 'Input';  d.Port = k;
end
ciktilar = {'hedefX', 'r1', 'r2', 'r3', 'faz', 'son'};
for k = 1:numel(ciktilar)
    d = Stateflow.Data(ch);  d.Name = ciktilar{k};  d.Scope = 'Output';  d.Port = k;
end

% Durumlar: {ad, entry eylemleri}
% NEDEN: 8 durum gercek hattaki is sirasini birebir izler. Her durum girildiginde
% (entry) cikislari ayarlar: konveyore yeni hedef ya da robota 'basla'.
D = { 'Giris',            'hedefX = 3; faz = 1; r1 = 0; r2 = 0; r3 = 0; son = 0;';
      'Istasyon1_Montaj', 'r1 = 1; faz = 2;';
      'Tasima_Ist2',      'r1 = 0; hedefX = 7; faz = 4;';
      'Istasyon2_Kaynak', 'r2 = 1; faz = 5;';
      'Tasima_Ist3',      'r2 = 0; hedefX = 10; faz = 6;';
      'Istasyon3_Kontrol','r3 = 1; faz = 7;';
      'Cikis',            'r3 = 0; hedefX = 15; faz = 8;';
      'Hat_Tamam',        'son = 1;' };
% Gecis kosullari (durum k -> k+1)
% Gecis kosullari: bant ZAMANA gore degil SINYALE gore ilerler. Araba 'vardi'
% sayilmasi icin hedefe 1 cm'den yakin ve hizi 0.02 m/s'den kucuk olmali;
% robot istasyonunda ise robot 'bitti' demeden hat ilerlemez.
G = { '[abs(x - hedefX) < 0.01 && abs(v) < 0.02]';
      '[r1Bitti > 0.5]';
      '[abs(x - hedefX) < 0.01 && abs(v) < 0.02]';
      '[r2Bitti > 0.5]';
      '[abs(x - hedefX) < 0.01 && abs(v) < 0.02]';
      '[r3Bitti > 0.5]';
      '[abs(x - hedefX) < 0.01 && abs(v) < 0.02]' };
n = size(D, 1);
S = cell(1, n);
for k = 1:n
    % Durumlari iki sutunlu bir izgaraya yerlestir (sema okunakli olsun).
    S{k} = Stateflow.State(ch);
    S{k}.LabelString = sprintf('%s\nentry: %s', D{k,1}, D{k,2});
    sutun = mod(k-1, 2);  satir = floor((k-1) / 2);
    S{k}.Position = [40 + sutun*320, 60 + satir*150, 230, 90];
end
% Varsayilan gecis
t0 = Stateflow.Transition(ch);
% Varsayilan gecis: simulasyon 'Giris' durumundan baslar.
t0.Destination = S{1};
t0.DestinationOClock = 0;
xs = S{1}.Position(1) + S{1}.Position(3)/2;  ys = S{1}.Position(2) - 30;
t0.SourceEndpoint = [xs ys];
t0.Midpoint = [xs ys + 15];
% Her durumu bir sonrakine kosuluyla bagla.
for k = 1:n-1
    tr = Stateflow.Transition(ch);
    tr.Source = S{k};
    tr.Destination = S{k+1};
    tr.LabelString = G{k};
end
end

function guvenlikDenetleyicisi(mdl, konum)
% ISO 10218 mantigi: uyari alaninda guvenli azaltilmis hiz, isik perdesi
% ihlalinde koruyucu durdurma, ihlal bitince 2 s bekleyip kontrollu yeniden baslama.
% GUVENLIK DENETLEYICISI: ISO 10218'deki 'guvenli azaltilmis hiz' ve 'koruyucu
% durdurma' mantigi. Giris: mesafe ve perde; cikis: hiz carpani ve durum.
blk = [mdl '/Guvenlik Denetleyicisi'];
add_block('sflib/Chart', blk, 'Position', konum);
rt = sfroot;
ch = rt.find('-isa', 'Stateflow.Chart', 'Path', blk);
ch.ActionLanguage = 'MATLAB';
ch.ChartUpdate = 'DISCRETE';
ch.SampleTime = '0.01';
girisler = {'mesafe', 'perde'};
for k = 1:numel(girisler)
    d = Stateflow.Data(ch);  d.Name = girisler{k};  d.Scope = 'Input';  d.Port = k;
end
ciktilar = {'hiz', 'durum'};
for k = 1:numel(ciktilar)
    d = Stateflow.Data(ch);  d.Name = ciktilar{k};  d.Scope = 'Output';  d.Port = k;
end
% 4 durum: Normal (tam hiz), Yavas Mod (%25), Koruyucu Durdurma (0),
% Sifirlama (perde kapandiktan sonra 2 s bekleme).
D = { 'Normal',            'hiz = 1; durum = 0;',    [ 40  60];
      'Yavas_Mod',         'hiz = 0.25; durum = 1;', [360  60];
      'Koruyucu_Durdurma', 'hiz = 0; durum = 2;',    [360 230];
      'Sifirlama',         'hiz = 0; durum = 2;',    [ 40 230] };
S = struct();
for k = 1:size(D, 1)
    st = Stateflow.State(ch);
    st.LabelString = sprintf('%s\nentry: %s', D{k,1}, D{k,2});
    st.Position = [D{k,3} 230 90];
    S.(D{k,1}) = st;
end
t0 = Stateflow.Transition(ch);
% Varsayilan durum: Normal.
t0.Destination = S.Normal;
t0.DestinationOClock = 0;
xs = S.Normal.Position(1) + S.Normal.Position(3)/2;  ys = S.Normal.Position(2) - 30;
t0.SourceEndpoint = [xs ys];
t0.Midpoint = [xs ys + 15];
% Gecisler. Perde her durumdan once gelir (en tehlikeli durum). Yavas moddan
% cikis 2.2 m'de: giris 2.0 m oldugu icin aradaki fark (histerezis) operator tam
% sinirda dururken sistemin gidip gelmesini onler. after(2, sec): 2 s bekle.
G = { 'Normal',            'Koruyucu_Durdurma', '[perde > 0.5]';
      'Normal',            'Yavas_Mod',         '[mesafe < 2.0]';
      'Yavas_Mod',         'Koruyucu_Durdurma', '[perde > 0.5]';
      'Yavas_Mod',         'Normal',            '[mesafe > 2.2]';
      'Koruyucu_Durdurma', 'Sifirlama',         '[perde < 0.5]';
      'Sifirlama',         'Koruyucu_Durdurma', '[perde > 0.5]';
      'Sifirlama',         'Yavas_Mod',         'after(2, sec)' };
for k = 1:size(G, 1)
    tr = Stateflow.Transition(ch);
    tr.Source = S.(G{k,1});
    tr.Destination = S.(G{k,2});
    tr.LabelString = G{k,3};
end
end

function modelDuzenle(mdl)
% Sunum icin: otomatik yerlesim, grup renkleri ve aciklama notlari.
try
    % NEDEN: Koddan eklenen bloklar ust uste binebiliyor. Sunumda modeli gosterirken
    % okunakli olsun diye bloklari otomatik yerlestiriyor, gruplari renklendiriyor
    % ve sol uste aciklama notlari yaziyoruz.
    Simulink.BlockDiagram.arrangeSystem(mdl);
    for i = 1:3
        Simulink.BlockDiagram.arrangeSystem(sprintf('%s/Robot %d', mdl, i));
    end
    Simulink.BlockDiagram.arrangeSystem([mdl '/Konveyor']);
catch hata
    warning('Otomatik yerlesim yapilamadi: %s', hata.message);
end
% Renk kodu: mavi robotlar, gri konveyor, sari Stateflow, turuncu guvenlik,
% yesil kayit.
renkVer(mdl, {'Robot 1', 'Robot 2', 'Robot 3'}, 'lightBlue');
renkVer(mdl, {'Konveyor'}, 'gray');
renkVer(mdl, {'Hat Yoneticisi', 'Guvenlik Denetleyicisi'}, 'yellow');
renkVer(mdl, {'Operator', 'Guvenlik Sensorleri', 'Hiz Sinirlayici', 'Operator Yolu', 'Senaryo Aktif', ...
        'Robot 2 Konumu', 'Hucre Siniri'}, 'orange');
renkVer(mdl, {'log_durum', 'log_qd', 'log_tau', 'log_ref', 'log_guv'}, 'green');
% Baslik ve aciklama notlari (modelin sol ustune)
% Notlari bloklarin sol ustune koymak icin modelin en sol ve en ust noktasini bul.
b = find_system(mdl, 'SearchDepth', 1, 'Type', 'Block');
kk = get_param(b, 'Position');
konumlar = vertcat(kk{:});
sol = min(konumlar(:,1));  ust = min(konumlar(:,2));
notlar = { 'OTOMOBIL MONTAJ HATTI - DIJITAL IKIZ (Simulink fizik modeli)', 18;
           'Mavi: robot alt sistemleri (yorunge uretici + kontrolcu 100 Hz + robot dinamigi)', 11;
           'Sari: Stateflow (hat yoneticisi ve guvenlik denetleyicisi)   Turuncu: guvenlik zinciri (ISO 10218)', 11;
           'Gri: konveyor dinamigi   Yesil: kayit (To Workspace, 20 Hz)', 11 };
yukseklik = 0;
for k = size(notlar, 1):-1:1
    a = Simulink.Annotation([mdl '/' notlar{k,1}]);
    a.FontSize = notlar{k,2};
    if k == 1, a.FontWeight = 'bold'; end
    yukseklik = yukseklik + notlar{k,2} * 2;
    a.Position = [sol, ust - 20 - yukseklik, sol + 900, ust - 20 - yukseklik + notlar{k,2} * 2];
end
end

function renkVer(mdl, bloklar, renk)
% Yardimci: verilen bloklarin arka plan rengini ayarlar.
for k = 1:numel(bloklar)
    set_param([mdl '/' bloklar{k}], 'BackgroundColor', renk);
end
end

function kayitBlogu(mdl, ad, konum, kaynaklar)
% Yardimci: birden cok sinyali Mux ile tek bir vektorde toplayip To Workspace
% blogu ile MATLAB'e kaydeder (0.05 s aralikla).
mux = [mdl '/Mux ' ad];
add_block('simulink/Signal Routing/Mux', mux, 'Inputs', num2str(numel(kaynaklar)), 'Position', konum);
add_block('simulink/Sinks/To Workspace', [mdl '/' ad], 'VariableName', ad, 'SaveFormat', 'Array', ...
          'SampleTime', '0.05', 'Position', [konum(3) + 40, mean(konum([2 4])) - 15, konum(3) + 130, mean(konum([2 4])) + 15]);
for k = 1:numel(kaynaklar)
    add_line(mdl, kaynaklar{k}, sprintf('Mux %s/%d', ad, k), 'autorouting', 'smart');
end
add_line(mdl, ['Mux ' ad '/1'], [ad '/1']);
end

function mfBlok(yol, konum, kod)
% Yardimci: MATLAB Function blogu ekler ve icine verilen kodu yazar.
% Blok ayrik (dijital) calisir. NEDEN: Ilk surumde bloklar surekli zamandaydi ve
% persistent degisken / disari cagri yasak oldugu icin hata veriyordu.
add_block('simulink/User-Defined Functions/MATLAB Function', yol, 'Position', konum);
rt = sfroot;
blk = rt.find('-isa', 'Stateflow.EMChart', 'Path', yol);
blk.Script = kod;
% Dijital kontrol: blok SIM.adim (10 ms = 100 Hz) ornekleme zamaniyla calisir
blk.ChartUpdate = 'DISCRETE';
blk.SampleTime = 'SIM.adim';
end

%% ---------------- MATLAB Function blok kodlari ----------------
function k = yoruungeKodu()
k = strjoin({
'function [q_ref, qd_ref, qdd_ref, yuk, olay, tutucu, bitti] = yorunge(basla, t, prog, hiz)'
'% Robot programini, Stateflow "basla" dedigi andan itibaren oynatir.'
'% hiz: guvenlik hiz carpani (1 = normal, 0.25 = yavas mod, 0 = durdurma).'
'% Program zamani tr, gercek zamandan hiz carpani kadar yavas ilerler.'
'persistent tBas tr tOnce'
'if isempty(tBas), tBas = -1; tr = 0; tOnce = 0; end'
'if basla > 0.5 && tBas < 0'
'    tBas = t;  tr = 0;  tOnce = t;'
'end'
'if tBas >= 0'
'    tr = tr + hiz * (t - tOnce);'
'    tOnce = t;'
'end'
'N = size(prog, 1);'
'dtp = prog(2,1) - prog(1,1);'
'trx = tr;'
'bitti = 0;'
'if trx >= prog(N,1)'
'    trx = prog(N,1);'
'    if tBas >= 0, bitti = 1; end'
'end'
'k = floor(trx / dtp) + 1;'
'if k > N - 1, k = N - 1; end'
'a = (trx - prog(k,1)) / dtp;'
'satir = (1 - a) * prog(k,:) + a * prog(k+1,:);'
'q_ref   = satir(2:7)'';'
'qd_ref  = hiz * satir(8:13)'';'
'qdd_ref = hiz^2 * satir(14:19)'';'
'yuk    = prog(k,20);'
'olay   = prog(k,21);'
'tutucu = satir(22);'
'if tBas < 0 || bitti > 0'
'    qd_ref = zeros(6,1);  qdd_ref = zeros(6,1);'
'end'
}, newline);
end

function k = operatorKodu()
k = strjoin({
'function [opX, opY, opGor] = operator(r2, t, yol, aktif)'
'% Bakim operatoru: Robot 2 calismaya basladiktan sonra yol tablosuna'
'% gore yurur. yol satirlari: [Robot 2 baslangicindan itibaren zaman, x, y]'
'persistent tBas'
'if isempty(tBas), tBas = -1; end'
'opX = yol(1,2);  opY = yol(1,3);  opGor = 0;'
'if aktif < 0.5, return; end'
'if r2 > 0.5 && tBas < 0, tBas = t; end'
'if tBas < 0, return; end'
'tr = t - tBas;'
'N = size(yol, 1);'
'if tr < yol(1,1) || tr > yol(N,1), return; end'
'k = 1;'
'while k < N - 1 && tr > yol(k+1,1)'
'    k = k + 1;'
'end'
'a = (tr - yol(k,1)) / max(yol(k+1,1) - yol(k,1), 1e-6);'
'opX = yol(k,2) + a * (yol(k+1,2) - yol(k,2));'
'opY = yol(k,3) + a * (yol(k+1,3) - yol(k,3));'
'opGor = 1;'
}, newline);
end

function k = sensorKodu()
k = strjoin({
'function [mesafe, perde] = sensorler(opX, opY, opGor, robotXY, hucre)'
'% Lazer alan tarayici: operatorun Robot 2 tabanina yatay mesafesi (m)'
'% Isik perdesi: operator hucre sinirlarinin icine girdi mi? (1 = ihlal)'
'mesafe = 99;  perde = 0;'
'if opGor > 0.5'
'    mesafe = sqrt((opX - robotXY(1))^2 + (opY - robotXY(2))^2);'
'    if opX > hucre(1) && opX < hucre(2) && opY > hucre(3) && opY < hucre(4)'
'        perde = 1;'
'    end'
'end'
}, newline);
end

function k = kontrolKodu()
k = strjoin({
'function tau = kontrolcu(q, qd, q_ref, qd_ref, qdd_ref, e_int, yuk, secim)'
'% secim = 1: PID + yercekimi kompanzasyonu,  secim = 2: hesaplanmis tork'
'coder.extrinsic(''simulink_5_kontrolcu'');'
'tau = zeros(6,1);'
'tau = simulink_5_kontrolcu(q, qd, q_ref, qd_ref, qdd_ref, e_int, yuk, secim);'
}, newline);
end

function k = dinamikKodu()
k = strjoin({
'function qdd = robot_dinamigi(q, qd, tau, yuk)'
'% M(q)qdd + C(q,qd)qd + G(q) = tau - B qd   ->   qdd'
'coder.extrinsic(''simulink_4_robot_dinamigi'');'
'qdd = zeros(6,1);'
'qdd = simulink_4_robot_dinamigi(q, qd, tau, yuk);'
}, newline);
end
