function samples = samplesGenFreqCtrl( p )
  if(p.randomFreqOn)
      samples.toneBin = genToneBin(p.fftLen);
  else
      samples.toneBin = p.fbin;
  end
  samples.data = genSineWave(p.fftLen, p.fs, samples.toneBin, p.vref, p.vcm);
  
end