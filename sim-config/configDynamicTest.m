function p = configDynamicTest
  % ADC parameter definition
  p.adcRadix = 2;
  p.adcResolution = 12;
  p.vref = 1.8;
  p.vcm = 0.9;
  
  % signal definition
  p.fs = 20e6; %ADC sampling rate（hz）
  p.fbin = 41;
  p.fftLen = 1024;
  %p.fftLen = 40960; %DNL/INL test
  p.randomFreqOn = 0;
  

  % cap parameter definition
  p.unitCu = 1e-15; %unit cap（F）
  p.nCap = 12; % number of Cap
  p.numberCapArrays = 1;% number of Cap Arrays
  p.mismatchStd = 0.05;
  p.matching = 'good'; % whether to consider matching
  
  p.window = 'hann';
end
