function toneBin = genToneBin(fftLen)
  upperLimit = floor(fftLen / 2) - 1;
    
    if upperLimit < 1
        error('fftLen is too small to generate valid frequency bins');
    end
    
    % Generate all possible integer candidates
    candidates = 1 : upperLimit;
    % Filter coprime numbers
    isCoprime = (gcd(candidates, fftLen) == 1);
    % Extract all eligible bins
    validBins = candidates(isCoprime);
    
    % Choose a bin at random
    if isempty(validBins)
        warning('No coprime numbers found; default value set to 1');
        toneBin = 1;
    else
        index = randi(length(validBins));
        toneBin = validBins(index);
    end

end