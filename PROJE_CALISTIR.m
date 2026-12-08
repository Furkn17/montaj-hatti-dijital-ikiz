% ==========================================================================
% DOSYA    : PROJE_CALISTIR.m
% GRUP     : BASLANGIC
% GOREVI   : Projenin tek giris noktasi. SECIM sayisiyla senaryo secilir.
% KULLANAN : Kullanici (F5 / Run)
% ==========================================================================
%% PROJE_CALISTIR - Otomobil Montaj Hatti Dijital Ikizi
% -------------------------------------------------------------------------
% Projenin tum senaryolari bu dosyadan calisir. Yapman gereken tek sey
% asagidaki SECIM sayisini degistirip dosyayi calistirmak (F5 / Run).
%
%   SECIM = 1 : Adim 1 + 3  - 3B montaj hatti ve kamerayla kalite kontrol (~50 s)
%   SECIM = 2 : Adim 3      - HATALI ARABA: kamera eksik kaynagi yakalar, RED (~50 s)
%   SECIM = 3 : Adim 2 + 4  - Simulink fizik modeli, iki kontrolcu, guvenlik (~5-6 dk)
%   SECIM = 4 : Adim 2 + 4  - kayitli Simulink sonuclarini hizlica oynat (simulasyon yok)
%   SECIM = 5 : Robot onizleme - tek robot surekli doner, durdurmak icin pencerede bir tusa bas
%   SECIM = 6 : Simulink modelini kur ve ac (simulasyon yok, sunumda modeli gostermek icin)
%
% VIDEO = true yaparsan secilen senaryonun animasyonu .mp4 olarak kaydedilir
% (fabrika_adim1.mp4, fabrika_adim1_hatali.mp4, fabrika_adim2.mp4 veya robot_onizleme.mp4).
%
% DOSYA HARITASI (dosya adlari grup_sira_ad bicimindedir; MATLAB'in Current Folder
% penceresinde gruplar alt alta siralanir):
%   dunya_1..6      : 3B fabrika dunyasi ve animasyon (fabrika, araba, kapi, operator, sahne)
%   cizim_1..5      : 3B cizim araclari (kutu, silindir, ekstruzyon, kapsul, stil)
%   robot_1..5      : robot modeli (DH), yuklu modeller, 3B robot govdesi, onizleme
%   kinematik_1     : ters kinematik ve hattin hareket plani (Adim 1)
%   simulink_1..6   : Simulink fizik modeli, kontrolculer, guvenlik zinciri (Adim 2 ve 4)
%   goruntu_1       : goruntu isleme ile kalite kontrol (Adim 3)
% -------------------------------------------------------------------------
% NEDEN: Hangi senaryonun calisacagini tek bir sayiyla secmek icin.
% Boylece sunumda dosyalari tek tek acmak gerekmez, sadece bu sayi degisir.
SECIM = 1;
% NEDEN: Video kaydi animasyonu yavaslattigi icin varsayilan olarak kapali.
% Sunum yedegi icin video almak istersek true yapariz.
VIDEO = false;

% NEDEN: MATLAB baska bir klasordeyken calistirilsa bile proje dosyalari
% bulunabilsin diye once bu dosyanin bulundugu klasore geciyoruz.
klasor = fileparts(mfilename('fullpath'));
if ~isempty(klasor), cd(klasor); end
% NEDEN: persistent degiskenli fonksiyonlar (simulink_5_kontrolcu, simulink_4_robot_dinamigi)
% onceki calismadan kalan eski degerleri kullanmasin diye hafizayi temizliyoruz.
clear functions                       % fonksiyonlarin en guncel hali kullanilsin

% NEDEN: Her SECIM degeri icin ilgili scripti dogru ayarlarla cagirmak.
switch SECIM
    case 1
        % Normal araba: Robot 2 butun kaynaklari yapar, kamera BASARILI der.
        HATALI_ARABA = false;  VIDEO_KAYDET = VIDEO;
        kinematik_1_hat_plani
    case 2
        % Hatali araba: Robot 2 bir kaynagi atlar, kameranin bunu yakalayip RED
        % demesini gostermek icin.
        HATALI_ARABA = true;   VIDEO_KAYDET = VIDEO;
        kinematik_1_hat_plani
    case 3
        % Simulink simulasyonu robot programlarina (fabrika_adim1_kayit.mat) ihtiyac duyar.
        % Dosya yoksa once Adim 1'i videosuz calistirip programlari uretiyoruz.
        sim_video = VIDEO;
        if ~isfile('fabrika_adim1_kayit.mat')
            HATALI_ARABA = false;  VIDEO_KAYDET = false;
            kinematik_1_hat_plani                % robot programlari once Adim 1'den uretilir
            sim_video = false;
        end
        % SIMULE_ET = true: Simulink modeli gercekten kurulup iki kontrolcuyle calistirilir.
        SIMULE_ET = true;   VIDEO_KAYDET = sim_video;
        simulink_3_calistir
    case 4
        % SECIM 4 simulasyonu tekrar calistirmaz; kayitli sonucu oynatir.
        % Kayit yoksa anlasilir bir hata mesaji veriyoruz.
        if ~isfile('fabrika_adim2_ham.mat')
            error('Kayitli Simulink sonucu yok. Once SECIM = 3 ile bir kez calistir.');
        end
        % SIMULE_ET = false: 5-6 dakikalik simulasyonu beklemeden sonuclari hizlica gostermek icin.
        SIMULE_ET = false;  VIDEO_KAYDET = VIDEO;
        simulink_3_calistir
    % Tek robotu yakindan gostermek icin (tasarimi anlatirken kullanilir).
    case 5
        VIDEO_KAYDET = VIDEO;
        robot_5_onizleme
    % Simulink modelini sadece kurup acar; sunumda bloklari gostermek icin.
    % Once hazirlik scripti modelin ihtiyac duydugu degiskenleri olusturur.
    case 6
        simulink_1_hazirlik
        simulink_2_model_olustur;
        open_system('fabrika_adim2')
    % Gecersiz bir sayi girilirse sessizce bir sey yapmak yerine uyariyoruz.
    otherwise
        error('SECIM 1 ile 6 arasinda olmali.');
end
