function decimalCode = binaryToDecimal(SarLogicData, p)
    bits = SarLogicData(:)';
    weights = 2 .^ (p.adcResolution - 1 : -1 : 0);
    decimalCode = sum(bits .* weights); 
end