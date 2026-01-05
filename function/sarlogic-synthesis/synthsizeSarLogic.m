function SarLogicData = synthsizeSarLogic(adcIn, p, capArray)
%  Check if parameters and inputs meet the requirements
  if (nargin < 3)
    error('Too few input arguments!');
  else
      if (abs(adcIn) > p.vref)
    error('Analog input is too large to be converted correctly!');
      end
  end
  
  if (abs(adcIn) > p.vref)
    error('Analog input is too large to be converted correctly!');
  end
  
  switchPosition = zeros(p.adcResolution, 1);
  
    
  for iBit = 1 :  p.adcResolution
      switchPosition(iBit) = 1;
      dacOut = cDAC(p.vref, switchPosition, capArray);
      compIn = adcIn + dacOut;
      if(compIn < 0)
          switchPosition(iBit) = 0;
      end
  end
  SarLogicData  = switchPosition;
  
end
