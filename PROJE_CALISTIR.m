%% PROJE_CALISTIR - Otomobil Montaj Hatti Dijital Ikizi
% -------------------------------------------------------------------------
% Projenin tum senaryolari bu dosyadan calisir. Yapman gereken tek sey
% asagidaki SECIM sayisini degistirip dosyayi calistirmak (F5 / Run).
%
%   SECIM = 1 : Adim 1 + 3  - 3B montaj hatti ve kamerayla kalite kontrol (~50 s)
%   SECIM = 2 : Adim 3      - HATALI ARABA: kamera eksik kaynagi yakalar, RED (~50 s)
%   SECIM = 3 : Adim 2 + 4  - Simulink fizik modeli, iki kontrolcu, guvenlik (~5-6 dk)
%   SECIM = 4 : Adim 2 + 4  - kayitli Simulink sonuclarini hizlica oynat (simulasyon yok)
%   SECIM = 5 : Robot onizleme - tek robotu yakindan, 6 eklemi sirayla oynatir
%   SECIM = 6 : Simulink modelini kur ve ac (simulasyon yok, sunumda modeli gostermek icin)
%
% VIDEO = true yaparsan secilen senaryonun animasyonu .mp4 olarak kaydedilir
% (fabrika_adim1.mp4, fabrika_adim1_hatali.mp4 veya fabrika_adim2.mp4).
% -------------------------------------------------------------------------
SECIM = 1;
VIDEO = false;

klasor = fileparts(mfilename('fullpath'));
if ~isempty(klasor), cd(klasor); end
clear functions                       % fonksiyonlarin en guncel hali kullanilsin

switch SECIM
    case 1
        HATALI_ARABA = false;  VIDEO_KAYDET = VIDEO;
        fabrika_adim1
    case 2
        HATALI_ARABA = true;   VIDEO_KAYDET = VIDEO;
        fabrika_adim1
    case 3
        sim_video = VIDEO;
        if ~isfile('fabrika_adim1_kayit.mat')
            HATALI_ARABA = false;  VIDEO_KAYDET = false;
            fabrika_adim1                % robot programlari once Adim 1'den uretilir
            sim_video = false;
        end
        SIMULE_ET = true;   VIDEO_KAYDET = sim_video;
        adim2_calistir
    case 4
        if ~isfile('fabrika_adim2_ham.mat')
            error('Kayitli Simulink sonucu yok. Once SECIM = 3 ile bir kez calistir.');
        end
        SIMULE_ET = false;  VIDEO_KAYDET = VIDEO;
        adim2_calistir
    case 5
        robot_onizleme
    case 6
        adim2_hazirlik
        adim2_model_olustur;
        open_system('fabrika_adim2')
    otherwise
        error('SECIM 1 ile 6 arasinda olmali.');
end
