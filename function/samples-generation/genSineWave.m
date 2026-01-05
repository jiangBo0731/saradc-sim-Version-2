function [adcIn] = genSineWave(fftLen, fs, toneBin, vref, vcm)
  
  ts = 1/ fs;
  fin = toneBin / fftLen *  fs;
  timeSeries = (0 : fftLen-1)' * ts; %Time sequence of the sampling points
  adcIn = vcm + (vref / 2) * sin(2 * pi * fin * timeSeries); 

end